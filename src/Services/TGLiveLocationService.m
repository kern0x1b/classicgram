#import "TGLiveLocationService.h"
#import "TGLiveLocationFix.h"
#import "TGLiveLocationMessageIdRemap.h"
#import "TGLiveLocationRehydration.h"
#import "TGLazyFramework.h"
#import "TGMessagePresentation.h"
#import "TGMessageService.h"
#import "TGNotificationCatalog.h"
#import "TDLib.h"
#import <float.h>

static const NSTimeInterval kLiveLocationRefreshInterval = 30.0;
static const NSInteger kLiveLocationMaxConsecutiveFailures = 3;
static const NSInteger kLiveLocationTerminalErrorCode = 400;
static const CLLocationDistance kLiveLocationDistanceFilter = 50.0;

CLLocationAccuracy TGLocationHundredMeters(void) {
	CLLocationAccuracy *value = TGFrameworkSymbol(@"CoreLocation", "kCLLocationAccuracyHundredMeters");
	return value ? *value : 100.0;
}

CLLocationDistance TGLocationDistanceFilterNone(void) {
	CLLocationDistance *value = TGFrameworkSymbol(@"CoreLocation", "kCLDistanceFilterNone");
	return value ? *value : DBL_MAX;
}

void TGLocationSetAllowsBackgroundUpdates(CLLocationManager *manager, BOOL allowed) {
	SEL selector = NSSelectorFromString(@"setAllowsBackgroundLocationUpdates:");
	if ([manager respondsToSelector:selector])
		[manager setValue:@(allowed) forKey:@"allowsBackgroundLocationUpdates"];
}

@interface TGLiveLocationShare : NSObject
@property (nonatomic, assign) int64_t messageId;
@property (nonatomic, assign) NSTimeInterval expiresAt;
@property (nonatomic, assign) NSInteger failureCount;
@end

@implementation TGLiveLocationShare
@end

@implementation TGLiveLocationService {
	NSMutableDictionary<NSNumber *, TGLiveLocationShare *> *_shares;
	NSMutableSet<NSNumber *> *_watchedChats;
	CLLocationManager *_manager;
	NSTimer *_ticker;
}

+ (instancetype)shared {
	static TGLiveLocationService *service = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		service = [[TGLiveLocationService alloc] init];
	});
	return service;
}

- (instancetype)init {
	self = [super init];
	if (self) {
		_shares = [[NSMutableDictionary alloc] init];
		_watchedChats = [[NSMutableSet alloc] init];
	}
	return self;
}

- (int64_t)activeMessageIdInChat:(int64_t)chatId {
	return [_shares[@(chatId)] messageId];
}

- (BOOL)hasActiveShares {
	return _shares.count > 0;
}

- (void)publishActiveStateFrom:(BOOL)wasActive {
	BOOL active = _shares.count > 0;
	if (active == wasActive)
		return;
	[TGMessageService setHasActiveLiveLocationShare:active];
	[TGLiveLocationActiveDidChange postObject:nil active:active];
}

- (CLLocationManager *)manager {
	if (!_manager) {
		Class managerClass = TGFrameworkClass(@"CoreLocation", @"CLLocationManager");
		if (!managerClass)
			return nil;
		_manager = [[managerClass alloc] init];
		_manager.delegate = self;
	}
	return _manager;
}

- (void)startSharingInChat:(int64_t)chatId
				  latitude:(double)latitude
				 longitude:(double)longitude
				   heading:(NSInteger)heading
				  accuracy:(double)accuracy
					period:(NSInteger)period
				   replyTo:(int64_t)replyToId
				completion:(void (^)(TDMessage *message, TDError *error))completion {
	[TGMessageService sendLiveLocationWithLatitude:latitude
										 longitude:longitude
										   heading:heading
										  accuracy:accuracy
											period:period
											toChat:chatId
										   replyTo:replyToId
										completion:^(TDMessage *message, TDError *error) {
											if (!error && message)
												[self beginShareInChat:chatId
															 messageId:message.identifier
															 expiresAt:[NSDate timeIntervalSinceReferenceDate] + period];
											if (completion)
												completion(message, error);
										}];
}

- (void)stopSharingInChat:(int64_t)chatId completion:(void (^)(TDError *error))completion {
	TGLiveLocationShare *share = _shares[@(chatId)];
	if (!share) {
		if (completion)
			completion(nil);
		return;
	}
	int64_t messageId = share.messageId;
	[TGMessageService stopLiveLocationWithChatId:chatId
									   messageId:messageId
									  completion:^(TDMessage *message, TDError *error) {
										  TGLiveLocationShare *current = self->_shares[@(chatId)];
										  if (!error && current && current.messageId == messageId)
											  [self endShareInChat:chatId];
										  if (completion)
											  completion(error);
									  }];
}

- (void)adoptOwnActiveShareInChat:(int64_t)chatId fromMessages:(NSArray<TGMessagePresentation *> *)messages {
	if (_shares[@(chatId)])
		return;
	NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
	int64_t messageId = TGOwnActiveLiveLocationMessageId(messages, now);
	if (!messageId)
		return;
	for (TGMessagePresentation *m in messages) {
		if (m.message.identifier != messageId)
			continue;
		[self beginShareInChat:chatId messageId:messageId expiresAt:m.liveExpiresAt];
		return;
	}
}

- (void)replaceMessageIdInChat:(int64_t)chatId
				  oldMessageId:(int64_t)oldMessageId
				  newMessageId:(int64_t)newMessageId {
	TGLiveLocationShare *share = _shares[@(chatId)];
	if (!share)
		return;
	share.messageId = TGRemappedLiveLocationMessageId(share.messageId, oldMessageId, newMessageId);
}

- (void)setCountdownWatched:(BOOL)watched forChat:(int64_t)chatId {
	if (watched)
		[_watchedChats addObject:@(chatId)];
	else
		[_watchedChats removeObject:@(chatId)];
	[self updateTicker];
}

- (void)beginShareInChat:(int64_t)chatId messageId:(int64_t)messageId expiresAt:(NSTimeInterval)expiresAt {
	BOOL wasActive = _shares.count > 0;
	TGLiveLocationShare *share = [[TGLiveLocationShare alloc] init];
	share.messageId = messageId;
	share.expiresAt = expiresAt;
	share.failureCount = 0;
	_shares[@(chatId)] = share;

	CLLocationManager *manager = self.manager;
	if (manager) {
		manager.desiredAccuracy = TGLocationHundredMeters();
		manager.distanceFilter = kLiveLocationDistanceFilter;
		Class managerClass = [manager class];
		CLAuthorizationStatus status = [managerClass respondsToSelector:@selector(authorizationStatus)]
			? [managerClass authorizationStatus]
			: kCLAuthorizationStatusAuthorizedAlways;
		if (status == kCLAuthorizationStatusAuthorizedAlways)
			TGLocationSetAllowsBackgroundUpdates(manager, YES);
		else if ([manager respondsToSelector:@selector(requestAlwaysAuthorization)])
			[manager requestAlwaysAuthorization];
		[manager startUpdatingLocation];
	}
	[self publishActiveStateFrom:wasActive];
	[self updateTicker];
	[TGLiveLocationDidChange postObject:nil];
}

- (void)endShareInChat:(int64_t)chatId {
	BOOL wasActive = _shares.count > 0;
	[_shares removeObjectForKey:@(chatId)];
	if (_shares.count == 0) {
		[_manager stopUpdatingLocation];
		TGLocationSetAllowsBackgroundUpdates(_manager, NO);
		_manager.distanceFilter = TGLocationDistanceFilterNone();
	}
	[self publishActiveStateFrom:wasActive];
	[self updateTicker];
	[TGLiveLocationDidChange postObject:nil];
}

- (void)expireSharesAt:(NSTimeInterval)now {
	for (NSNumber *key in [_shares allKeys]) {
		TGLiveLocationShare *share = _shares[key];
		if (share && share.expiresAt <= now)
			[self endShareInChat:key.longLongValue];
	}
}

- (void)updateTicker {
	BOOL needed = _shares.count > 0 || _watchedChats.count > 0;
	if (needed && !_ticker) {
		_ticker = [NSTimer scheduledTimerWithTimeInterval:kLiveLocationRefreshInterval
												   target:self
												 selector:@selector(tick)
												 userInfo:nil
												  repeats:YES];
	} else if (!needed && _ticker) {
		[_ticker invalidate];
		_ticker = nil;
	}
}

- (void)tick {
	[self expireSharesAt:[NSDate timeIntervalSinceReferenceDate]];
	if (_watchedChats.count)
		[TGLiveLocationDidChange postObject:nil];
	[self updateTicker];
}

- (void)stopAllSharesForDeniedAccess {
	for (NSNumber *key in [_shares allKeys]) {
		int64_t chatId = key.longLongValue;
		[TGLiveLocationShareFailed postObject:nil chatId:chatId reason:@"denied"];
		[self stopSharingInChat:chatId completion:nil];
	}
}

- (void)locationManager:(CLLocationManager *)manager didUpdateLocations:(NSArray *)locations {
	[self expireSharesAt:[NSDate timeIntervalSinceReferenceDate]];
	CLLocation *fix = [locations lastObject];
	if (!fix)
		return;
	for (NSNumber *key in [_shares allKeys]) {
		TGLiveLocationShare *share = _shares[key];
		if (share)
			[self sendFix:fix toShare:share inChat:key.longLongValue];
	}
}

- (void)sendFix:(CLLocation *)fix toShare:(TGLiveLocationShare *)share inChat:(int64_t)chatId {
	int64_t trackedMessageId = share.messageId;
	[TGMessageService updateLiveLocation:trackedMessageId
								  inChat:chatId
								latitude:fix.coordinate.latitude
							   longitude:fix.coordinate.longitude
								 heading:TGLiveLocationHeadingFromCourse(fix.course)
								accuracy:TGLiveLocationAccuracyFromFix(fix.horizontalAccuracy)
							  completion:^(BOOL ok, NSInteger errorCode) {
								  TGLiveLocationShare *current = self->_shares[@(chatId)];
								  if (!current || current.messageId != trackedMessageId)
									  return;
								  if (ok) {
									  current.failureCount = 0;
									  return;
								  }
								  BOOL terminal = errorCode == kLiveLocationTerminalErrorCode;
								  if (!terminal) {
									  current.failureCount++;
									  if (current.failureCount < kLiveLocationMaxConsecutiveFailures)
										  return;
								  }
								  [self endShareInChat:chatId];
								  [TGLiveLocationShareFailed postObject:nil chatId:chatId reason:@"update"];
							  }];
}

- (void)locationManager:(CLLocationManager *)manager didFailWithError:(NSError *)error {
	if (![error.domain isEqualToString:kCLErrorDomain] || error.code != kCLErrorDenied)
		return;
	[self stopAllSharesForDeniedAccess];
}

- (void)locationManager:(CLLocationManager *)manager didChangeAuthorizationStatus:(CLAuthorizationStatus)status {
	if (status == kCLAuthorizationStatusDenied || status == kCLAuthorizationStatusRestricted) {
		[self stopAllSharesForDeniedAccess];
		return;
	}
	if (status == kCLAuthorizationStatusAuthorizedAlways && _shares.count)
		TGLocationSetAllowsBackgroundUpdates(manager, YES);
}

@end
