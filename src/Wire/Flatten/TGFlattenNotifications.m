#import "TGFlattenNotifications.h"
#import "TGClient+Notifications.h"

const NSInteger kNotificationMuteForever = INT32_MAX;

id TGNotifPick(NSDictionary *changes, NSDictionary *current, NSString *key) {
	id value = [changes isKindOfClass:[NSDictionary class]] ? changes[key] : nil;
	if ([value isKindOfClass:[NSNumber class]])
		return value;
	return current[key] ?: @(0);
}
