#import "TGFlattenNotifications.h"
#import "TGClient+Notifications.h"
#import "TGFlattenValues.h"

const NSInteger kNotificationMuteForever = INT32_MAX;

NSString *TGNotifScopeType(NSString *scope) {
	if ([TGFlattenStringOf(scope) isEqualToString:@"groups"])
		return @"notificationSettingsScopeGroupChats";
	if ([TGFlattenStringOf(scope) isEqualToString:@"channels"])
		return @"notificationSettingsScopeChannelChats";
	return @"notificationSettingsScopePrivateChats";
}

id TGNotifPick(NSDictionary *changes, NSDictionary *current, NSString *key) {
	id value = [changes isKindOfClass:[NSDictionary class]] ? changes[key] : nil;
	if ([value isKindOfClass:[NSNumber class]])
		return value;
	return current[key] ?: @(0);
}
