#import "TGNotificationsFields.h"

NSString *TGNotificationsIdentifier(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

NSString *TGNotificationsText(id value) {
	return [value isKindOfClass:[NSString class]] ? value : nil;
}

BOOL TGNotificationsBool(id value) {
	return [value isKindOfClass:[NSNumber class]] && [value boolValue];
}

NSInteger TGNotificationsInt(id value) {
	return [value isKindOfClass:[NSNumber class]] ? [value integerValue] : 0;
}
