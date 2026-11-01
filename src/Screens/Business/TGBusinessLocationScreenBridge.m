#import "TGBusinessLocationScreenBridge.h"
#import "TGClient.h"

@implementation TGBusinessLocationScreenBridge

- (long long)sessionUserId {
	return [[TGClient shared].me[@"id"] longLongValue];
}

- (BOOL)deleteRowShownWithAddressText:(NSString *)addressText hasPoint:(BOOL)hasPoint {
	return hasPoint || addressText.length > 0;
}

@end
