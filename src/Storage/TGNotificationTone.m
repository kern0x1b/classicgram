#import "TGNotificationTone.h"
#import "TGPreferenceFaultNotice.h"
#import "TGPreferences.h"
#import "TGStrings.h"

const long long TGNotificationToneSystem = -1;

@implementation TGNotificationTone

+ (NSArray *)builtInToneIds {
	return @[ @0, @3, @4, @5, @6, @7, @8, @9 ];
}

+ (NSArray *)builtInToneNames {
	return @[
		TGStr_NotificationsSound_Tritone(),
		TGStr_NotificationsSound_Tremolo(),
		TGStr_NotificationsSound_Alert(),
		TGStr_NotificationsSound_Bell(),
		TGStr_NotificationsSound_Calypso(),
		TGStr_NotificationsSound_Chime(),
		TGStr_NotificationsSound_Glass(),
		TGStr_NotificationsSound_Telegraph(),
	];
}

+ (NSString *)nameForToneId:(long long)toneId {
	NSInteger index = [[self builtInToneIds] indexOfObject:@(toneId)];
	if (index == NSNotFound)
		return TGStr_UserInfo_NotificationsDefault();
	return [self builtInToneNames][index];
}

+ (long long)selectedToneId {
	NSError *error = nil;
	long long toneId = [TGPreferences notificationToneIdWithError:&error];
	if (!error)
		return toneId;
	if ([TGPreferences resetNotificationToneIdAfterFault:error])
		[TGPreferenceFaultNotice reportResetOfSetting:TGStr_Notifications_TextTone()];
	return [TGPreferences notificationToneIdWithError:NULL];
}

+ (void)setSelectedToneId:(long long)toneId {
	[TGPreferences setNotificationToneId:toneId];
}

@end
