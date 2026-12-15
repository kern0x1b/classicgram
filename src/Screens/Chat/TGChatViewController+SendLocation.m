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
#import "TGLiveLocationExpiry.h"
#import "TGLiveLocationFix.h"
#import "TGLiveLocationService.h"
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

static const NSTimeInterval kLocationFetchTimeout = 20.0;

@implementation TGChatViewController (SendLocation)
- (BOOL)chatHasPendingLiveLocationCountdown {
	if ([[TGLiveLocationService shared] activeMessageIdInChat:self.chatId])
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

- (void)refreshLiveLocationCountdownWatch {
	BOOL watched = self.view.window != nil && [self chatHasPendingLiveLocationCountdown];
	[[TGLiveLocationService shared] setCountdownWatched:watched forChat:self.chatId];
}

- (void)liveLocationDidChange {
	for (TGMessagePresentation *m in self.messages) {
		if (m.message.content.kind != TDMessageContentKindMessageLiveLocation)
			continue;
		NSNumber *messageId = [m.messageId isKindOfClass:NSNumber.class] ? m.messageId : nil;
		if (messageId)
			[self tg_invalidateLayoutForMessageId:messageId.longLongValue];
	}
	[self.table reloadData];
	[self refreshLiveLocationCountdownWatch];
}

- (void)liveLocationShareFailedWithReason:(NSString *)reason {
	if ([reason isEqualToString:@"denied"])
		[self showAlertTitle:TGStr_AccessDenied_Title() message:TGStr_AccessDenied_Location()];
	else
		[self showAlertTitle:TGStr_Alert_Title_Toast_CouldNotUpdateLiveLocation() message:TGStr_Toast_CouldNotUpdateLiveLocation()];
}

- (void)sendCurrentLocation {
	if (!self.locationManager) {
		self.locationManager = [[CLLocationManager alloc] init];
		self.locationManager.delegate = self;
		self.locationManager.desiredAccuracy = TGLocationHundredMeters();
	}
	[self startLocationUpdatesRequestingAuthorizationIfNeeded];
}

- (BOOL)startLocationUpdatesRequestingAuthorizationIfNeeded {
	Class managerClass = [self.locationManager class];
	CLAuthorizationStatus status = [managerClass authorizationStatus];
	if (status == kCLAuthorizationStatusDenied || status == kCLAuthorizationStatusRestricted) {
		self.locationMode = nil;
		[self showAlertTitle:TGStr_AccessDenied_Title() message:TGStr_AccessDenied_Location()];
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
	[self.locationManager stopUpdatingLocation];
	self.locationMode = nil;
	self.venuePrefetchedLocation = nil;
	self.venueGeocodedAddress = nil;
	[self showAlertTitle:TGStr_Alert_Title_LocationUnavailable() message:nil];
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
								  options:[self sendOptionsDictionary]
							   completion:[self mediaSendCompletionWithTitle:TGStr_Toast_CouldNotSendMessage() afterSend:nil]];
	self.venueTitle = nil;
	self.venueAddress = nil;
	self.venuePrefetchedLocation = nil;
	self.venueGeocodedAddress = nil;
	self.locationMode = nil;
	[self clearComposeState];
}

- (void)locationManager:(CLLocationManager *)manager
	 didUpdateLocations:(NSArray *)locations {
	CLLocation *fix = [locations lastObject];
	NSString *mode = self.locationMode ?: @"point";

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
		CLGeocoder *geocoder = [[CLGeocoder alloc] init];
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
	if (self.locationMode.length)
		self.locationMode = nil;
	[self showAlertTitle:TGStr_AccessDenied_Title() message:TGStr_AccessDenied_Location()];
}

- (void)locationManager:(CLLocationManager *)manager didChangeAuthorizationStatus:(CLAuthorizationStatus)status {
	if (status == kCLAuthorizationStatusNotDetermined)
		return;
	if (status == kCLAuthorizationStatusDenied || status == kCLAuthorizationStatusRestricted) {
		if (!self.locationMode.length)
			return;
		[self cancelLocationFetchTimeout];
		self.locationMode = nil;
		[self showAlertTitle:TGStr_AccessDenied_Title() message:TGStr_AccessDenied_Location()];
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
	[sheet tg_showFromRect:self.sheetAnchorRect inView:self.view];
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
	[[TGLiveLocationService shared] startSharingInChat:self.chatId
											 latitude:latitude
											longitude:longitude
											  heading:heading
											 accuracy:accuracy
											   period:period
											  replyTo:self.replyToId
										   completion:^(TDMessage *message, TDError *error) {
											   TGChatViewController *strongSelf = weakSelf;
											   if (!strongSelf)
												   return;
											   if (error || !message) {
												   [strongSelf showAlertTitle:TGStr_Alert_Title_CouldNotShareLiveLocation() message:TGFriendlyErrorText(error.message, TGStr_Toast_CouldNotShareLiveLocation())];
												   return;
											   }
											   [TGSnackbar showInView:strongSelf.view text:sharingText seconds:3 onCommit:nil];
											   [strongSelf reload];
										   }];
}
@end
