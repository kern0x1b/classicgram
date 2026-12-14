#import "TDLib.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGAssetPicker.h"
#import "TGChatService.h"
#import "TGChatViewController.h"
#import "TGChatViewControllerInternal.h"
#import "TGClient+AiWriting.h"
#import "TGClient+ChatList.h"
#import "TGClient+ChatState.h"
#import "TGClient+Groups.h"
#import "TGClient+MessageContent.h"
#import "TGClient+Messages.h"
#import "TGClient+Network.h"
#import "TGClient+Notifications.h"
#import "TGClient+Premium.h"
#import "TGClient+SecretChats.h"
#import "TGClient+TDSenders.h"
#import "TGClient+Translation.h"
#import "TGClient.h"
#import "TGContactsService.h"
#import "TGFlattenTranslationAnswer.h"
#import "TGForwardChunking.h"
#import "TGForwardPicker.h"
#import "TGFriendlyError.h"
#import "TGGroupService.h"
#import "TGGroupsDerivation.h"
#import "TGImageStaging.h"
#import "TGLazyFramework.h"
#import "TGLiveLocationExpiry.h"
#import "TGLiveLocationFix.h"
#import "TGLocalization.h"
#import "TGMediaSendPreviewViewController.h"
#import "TGMessageActionsSheet.h"
#import "TGMessageMedia.h"
#import "TGMessageModel.h"
#import "TGMessageService.h"
#import "TGNetworkDerivation.h"
#import "TGPopupMenu.h"
#import "TGProfileService.h"
#import "TGQuotePickerViewController.h"
#import "TGReactionPickerView.h"
#import "TGRichText.h"
#import "TGSeenByViewController.h"
#import "TGSettingsService.h"
#import "TGSnackbar.h"
#import "TGStickerCatalogService.h"
#import "TGStrings.h"
#import "TGTextSelectionOverlay.h"
#import "TGTheme.h"
#import "TGTranslationLanguageCode.h"
#import "TGTranslationResponseStaleness.h"
#import <AssetsLibrary/AssetsLibrary.h>
#import <MediaPlayer/MediaPlayer.h>
#import <MobileCoreServices/MobileCoreServices.h>
#import <float.h>

static CLLocationAccuracy TGHundredMeters(void) {
	CLLocationAccuracy *value = TGFrameworkSymbol(@"CoreLocation",
		"kCLLocationAccuracyHundredMeters");
	return value ? *value : 100.0;
}

static CLLocationDistance TGDistanceFilterNone(void) {
	CLLocationDistance *value = TGFrameworkSymbol(@"CoreLocation", "kCLDistanceFilterNone");
	return value ? *value : DBL_MAX;
}

static const NSInteger kLiveLocationMaxConsecutiveFailures = 3;
static const NSInteger kLiveLocationTerminalErrorCode = 400;
static const NSTimeInterval kLiveLocationRefreshInterval = 30.0;
static const NSTimeInterval kLocationFetchTimeout = 20.0;

static void TGSetAllowsBackgroundLocationUpdates(CLLocationManager *manager, BOOL allowed) {
	SEL selector = NSSelectorFromString(@"setAllowsBackgroundLocationUpdates:");
	if ([manager respondsToSelector:selector])
		[manager setValue:@(allowed) forKey:@"allowsBackgroundLocationUpdates"];
}

@implementation TGChatViewController (SendLocation)
- (void)stopLiveLocationTrackingCleanup {
	self.liveLocationFailureCount = 0;
	[TGMessageService setHasActiveLiveLocationShare:NO];
	TGSetAllowsBackgroundLocationUpdates(self.locationManager, NO);
	self.locationManager.distanceFilter = TGDistanceFilterNone();
	[self.locationManager stopUpdatingLocation];
}

- (TGMessagePresentation *)trackedLiveLocationMessage {
	if (!self.liveLocationMessageId)
		return nil;
	for (TGMessagePresentation *m in self.messages)
		if (m.message.identifier == self.liveLocationMessageId)
			return m;
	return nil;
}

- (BOOL)liveLocationTrackingHasExpired {
	TGMessagePresentation *tracked = [self trackedLiveLocationMessage];
	if (!tracked)
		return NO;
	return TGLiveLocationHasExpired(tracked.livePeriod, tracked.liveExpiresAt, [NSDate timeIntervalSinceReferenceDate]);
}

- (void)stopExpiredLiveLocationTracking {
	int64_t expiredMessageId = self.liveLocationMessageId;
	self.liveLocationMessageId = 0;
	self.locationMode = nil;
	[self stopLiveLocationTrackingCleanup];
	[TGMessageService stopLiveLocation:expiredMessageId inChat:self.chatId completion:nil];
	[self refreshLiveLocationTimerState];
}

- (BOOL)chatHasPendingLiveLocationCountdown {
	if (self.liveLocationMessageId)
		return YES;
	NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
	for (TGMessagePresentation *m in self.messages) {
		if (m.message.content.kind != TDMessageContentKindMessageLiveLocation)
			continue;
		if (!TGLiveLocationHasExpired(m.livePeriod, m.liveExpiresAt, now))
			return YES;
	}
	return NO;
}

- (void)refreshLiveLocationTimerState {
	BOOL needed = [self chatHasPendingLiveLocationCountdown];
	if (needed == (self.liveLocationRefreshTimer != nil))
		return;
	if (needed) {
		self.liveLocationRefreshTimer = [NSTimer scheduledTimerWithTimeInterval:kLiveLocationRefreshInterval
																		  target:self
																		selector:@selector(liveLocationRefreshTimerFired)
																		userInfo:nil
																		 repeats:YES];
	} else {
		[self.liveLocationRefreshTimer invalidate];
		self.liveLocationRefreshTimer = nil;
	}
}

- (void)liveLocationRefreshTimerFired {
	if ([self liveLocationTrackingHasExpired])
		[self stopExpiredLiveLocationTracking];
	for (TGMessagePresentation *m in self.messages) {
		if (m.message.content.kind != TDMessageContentKindMessageLiveLocation)
			continue;
		NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
		if (messageId)
			[self tg_invalidateLayoutForMessageId:messageId.longLongValue];
	}
	[self.table reloadData];
	[self refreshLiveLocationTimerState];
}

- (void)sendCurrentLocation {
	if (!self.locationManager) {
		Class managerClass = TGFrameworkClass(@"CoreLocation", @"CLLocationManager");
		if (!managerClass) {
			[self showAlertTitle:@"" message:TGStr_Chat_LocationIsNotAvailable()];
			return;
		}
		self.locationManager = [[managerClass alloc] init];
		self.locationManager.delegate = self;
		self.locationManager.desiredAccuracy = TGHundredMeters();
	}
	[self startLocationUpdatesRequestingAuthorizationIfNeeded];
}

- (BOOL)startLocationUpdatesRequestingAuthorizationIfNeeded {
	Class managerClass = [self.locationManager class];
	CLAuthorizationStatus status = [managerClass respondsToSelector:@selector(authorizationStatus)]
		? [managerClass authorizationStatus]
		: kCLAuthorizationStatusAuthorizedAlways;
	if (status == kCLAuthorizationStatusDenied || status == kCLAuthorizationStatusRestricted) {
		self.locationMode = nil;
		[self showAlertTitle:@"" message:TGStr_AccessDenied_Location()];
		return NO;
	}
	if (status == kCLAuthorizationStatusNotDetermined) {
		if ([self.locationManager respondsToSelector:@selector(requestWhenInUseAuthorization)])
			[self.locationManager requestWhenInUseAuthorization];
		return NO;
	}
	[self.locationManager startUpdatingLocation];
	[self scheduleLocationFetchTimeout];
	return YES;
}

- (void)scheduleLocationFetchTimeout {
	[self cancelLocationFetchTimeout];
	if ([self.locationMode isEqualToString:@"tracking"])
		return;
	self.locationFetchTimeoutTimer = [NSTimer scheduledTimerWithTimeInterval:kLocationFetchTimeout
																	   target:self
																	 selector:@selector(locationFetchTimedOut)
																	 userInfo:nil
																	  repeats:NO];
}

- (void)cancelLocationFetchTimeout {
	[self.locationFetchTimeoutTimer invalidate];
	self.locationFetchTimeoutTimer = nil;
}

- (void)locationFetchTimedOut {
	self.locationFetchTimeoutTimer = nil;
	if ([self.locationMode isEqualToString:@"tracking"])
		return;
	[self.locationManager stopUpdatingLocation];
	self.locationMode = nil;
	self.venuePrefetchedLocation = nil;
	self.venueGeocodedAddress = nil;
	[self showAlertTitle:@"" message:TGStr_Chat_LocationIsNotAvailable()];
}

- (void)prefetchVenueLocation {
	self.venuePrefetchedLocation = nil;
	self.venueGeocodedAddress = nil;
	self.locationMode = @"venuePrefetch";
	[self sendCurrentLocation];
}

- (void)sendVenueWithCachedLocation:(CLLocation *)fix {
	if (!fix || !self.venueTitle.length)
		return;
	[TGMessageService sendVenueWithTitle:self.venueTitle
								  address:(self.venueAddress ?: @"")
				 latitude:fix.coordinate.latitude
								longitude:fix.coordinate.longitude
								   toChat:self.chatId
								  replyTo:self.replyToId
								  options:[self sendOptionsDictionary]];
	self.venueTitle = nil;
	self.venueAddress = nil;
	self.venuePrefetchedLocation = nil;
	self.venueGeocodedAddress = nil;
	self.locationMode = nil;
	[self clearComposeState];
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kDeferredActionDelay * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{ [self reload]; });
}

- (void)locationManager:(CLLocationManager *)manager
	 didUpdateLocations:(NSArray *)locations {
	CLLocation *fix = [locations lastObject];
	NSString *mode = self.locationMode ?: @"point";

	if ([mode isEqualToString:@"tracking"]) {
		if ([self liveLocationTrackingHasExpired]) {
			[self stopExpiredLiveLocationTracking];
			return;
		}
		if (fix && self.liveLocationMessageId) {
			__weak typeof(self) weakSelf = self;
			int64_t trackedMessageId = self.liveLocationMessageId;
			[TGMessageService updateLiveLocation:trackedMessageId
										   inChat:self.chatId
										 latitude:fix.coordinate.latitude
										longitude:fix.coordinate.longitude
										  heading:TGLiveLocationHeadingFromCourse(fix.course)
										 accuracy:TGLiveLocationAccuracyFromFix(fix.horizontalAccuracy)
								   completion:^(BOOL ok, NSInteger errorCode) {
									typeof(self) strongSelf = weakSelf;
									if (!strongSelf || strongSelf.liveLocationMessageId != trackedMessageId)
										return;
									if (ok) {
										strongSelf.liveLocationFailureCount = 0;
										return;
									}
									BOOL terminal = errorCode == kLiveLocationTerminalErrorCode;
									if (!terminal) {
										strongSelf.liveLocationFailureCount++;
										if (strongSelf.liveLocationFailureCount < kLiveLocationMaxConsecutiveFailures)
											return;
									}
									strongSelf.liveLocationMessageId = 0;
									strongSelf.locationMode = nil;
									[strongSelf stopLiveLocationTrackingCleanup];
									[strongSelf refreshLiveLocationTimerState];
									[strongSelf showAlertTitle:@"" message:TGStr_Toast_CouldNotUpdateLiveLocation()];
								   }];
		}
		return;
	}

	[manager stopUpdatingLocation];
	[self cancelLocationFetchTimeout];
	if (!fix)
		return;

	if ([mode isEqualToString:@"live"]) {
		self.locationMode = nil;
		[self chooseLiveLocationPeriodForLatitude:fix.coordinate.latitude
										 longitude:fix.coordinate.longitude
										   heading:TGLiveLocationHeadingFromCourse(fix.course)
										  accuracy:TGLiveLocationAccuracyFromFix(fix.horizontalAccuracy)];
		return;
	}

	if ([mode isEqualToString:@"venue"]) {
		[self sendVenueWithCachedLocation:fix];
		return;
	}

	if ([mode isEqualToString:@"venuePrefetch"]) {
		self.locationMode = nil;
		self.venuePrefetchedLocation = fix;
		Class geocoderClass = TGFrameworkClass(@"CoreLocation", @"CLGeocoder");
		if (!geocoderClass)
			return;
		CLGeocoder *geocoder = [[geocoderClass alloc] init];
		__weak typeof(self) weakSelf = self;
		[geocoder reverseGeocodeLocation:fix completionHandler:^(NSArray *placemarks, NSError *error) {
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf || error || !placemarks.count)
				return;
			CLPlacemark *place = placemarks[0];
			NSMutableArray *streetParts = [NSMutableArray array];
			if (place.subThoroughfare.length)
				[streetParts addObject:place.subThoroughfare];
			if (place.thoroughfare.length)
				[streetParts addObject:place.thoroughfare];
			NSString *street = [[streetParts componentsJoinedByString:@" "]
				stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
			NSMutableArray *parts = [NSMutableArray array];
			if (street.length)
				[parts addObject:street];
			if (place.locality.length)
				[parts addObject:place.locality];
			if (parts.count)
				strongSelf.venueGeocodedAddress = [parts componentsJoinedByString:@", "];
		}];
		return;
	}

	self.locationMode = nil;
	[TGMessageService sendLocation:fix.coordinate.latitude
						  longitude:fix.coordinate.longitude
							 toChat:self.chatId
							options:[self sendOptionsDictionary]];
}

- (void)locationManager:(CLLocationManager *)manager didFailWithError:(NSError *)error {
	[manager stopUpdatingLocation];
	[self cancelLocationFetchTimeout];
	if (![error.domain isEqualToString:kCLErrorDomain] || error.code != kCLErrorDenied)
		return;
	if ([self.locationMode isEqualToString:@"tracking"] && self.liveLocationMessageId)
		[self stopExpiredLiveLocationTracking];
	else if (self.locationMode.length)
		self.locationMode = nil;
	[self showAlertTitle:@"" message:TGStr_AccessDenied_Location()];
}

- (void)locationManager:(CLLocationManager *)manager didChangeAuthorizationStatus:(CLAuthorizationStatus)status {
	if (status == kCLAuthorizationStatusNotDetermined)
		return;
	if (status == kCLAuthorizationStatusDenied || status == kCLAuthorizationStatusRestricted) {
		if (!self.locationMode.length)
			return;
		[self cancelLocationFetchTimeout];
		if ([self.locationMode isEqualToString:@"tracking"] && self.liveLocationMessageId)
			[self stopExpiredLiveLocationTracking];
		else
			self.locationMode = nil;
		[self showAlertTitle:@"" message:TGStr_AccessDenied_Location()];
		return;
	}
	if ([self.locationMode isEqualToString:@"tracking"]) {
		if (status == kCLAuthorizationStatusAuthorizedAlways)
			TGSetAllowsBackgroundLocationUpdates(manager, YES);
		return;
	}
	if (self.locationMode.length) {
		[manager startUpdatingLocation];
		[self scheduleLocationFetchTimeout];
	}
}

- (void)chooseLiveLocationPeriodForLatitude:(double)latitude
								   longitude:(double)longitude
									 heading:(NSInteger)heading
									accuracy:(double)accuracy {
	NSArray *actions = @[
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Map_LiveLocationFor15Minutes() action:@"900"],
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Map_LiveLocationFor1Hour() action:@"3600"],
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Map_LiveLocationFor8Hours() action:@"28800"],
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:@"cancel" type:TGActionSheetActionTypeCancel],
	];

	__weak typeof(self) weakSelf = self;
	TGActionSheet *sheet = [[TGActionSheet alloc]
		initWithTitle:TGStr_Map_ShareLiveLocation()
			  actions:actions
		  actionBlock:^(__unused id target, NSString *action) {
			  TGChatViewController *strongSelf = weakSelf;
			  if (!strongSelf || [action isEqualToString:@"cancel"])
				  return;
			  [strongSelf startLiveLocationWithLatitude:latitude
											   longitude:longitude
												 heading:heading
												accuracy:accuracy
												  period:[action integerValue]];
		  }
			   target:self];
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1) inView:self.view];
}

- (void)startLiveLocationWithLatitude:(double)latitude
							 longitude:(double)longitude
							   heading:(NSInteger)heading
							  accuracy:(double)accuracy
								period:(NSInteger)period {
	NSString *durationText;
	switch (period) {
		case 900:
			durationText = TGStr_Map_LiveLocationFor15Minutes();
			break;
		case 28800:
			durationText = TGStr_Map_LiveLocationFor8Hours();
			break;
		default:
			durationText = TGStr_Map_LiveLocationFor1Hour();
			break;
	}
	NSString *sharingText = TGStr_Chat_SharingYourLocationFormat(durationText);

	__weak typeof(self) weakSelf = self;
	[TGMessageService sendLiveLocationWithLatitude:latitude
										   longitude:longitude
											 heading:heading
											accuracy:accuracy
											  period:period
											  toChat:self.chatId
											 replyTo:self.replyToId
										  completion:^(TDMessage *message, TDError *error) {
											  TGChatViewController *strongSelf = weakSelf;
											  if (!strongSelf)
												  return;
											  if (error || !message) {
												  [TGSnackbar showInView:strongSelf.view
																	 text:TGFriendlyErrorText(error.message, TGStr_Toast_CouldNotShareLiveLocation())
																  seconds:3
																 onCommit:nil];
												  return;
											  }
											  strongSelf.liveLocationMessageId = message.identifier;
											  strongSelf.locationMode = @"tracking";
											  strongSelf.liveLocationFailureCount = 0;
											  strongSelf.locationManager.desiredAccuracy = TGHundredMeters();
											  strongSelf.locationManager.distanceFilter = 50;
											  Class managerClass = [strongSelf.locationManager class];
											  CLAuthorizationStatus authStatus = [managerClass respondsToSelector:@selector(authorizationStatus)]
												  ? [managerClass authorizationStatus]
												  : kCLAuthorizationStatusAuthorizedAlways;
											  if (authStatus == kCLAuthorizationStatusAuthorizedAlways)
												  TGSetAllowsBackgroundLocationUpdates(strongSelf.locationManager, YES);
											  else if ([strongSelf.locationManager respondsToSelector:@selector(requestAlwaysAuthorization)])
												  [strongSelf.locationManager requestAlwaysAuthorization];
											  [TGMessageService setHasActiveLiveLocationShare:YES];
											  [strongSelf.locationManager startUpdatingLocation];
											  [strongSelf refreshLiveLocationTimerState];
											  [TGSnackbar showInView:strongSelf.view text:sharingText seconds:3 onCommit:nil];
											  [strongSelf reload];
										  }];
}
@end
