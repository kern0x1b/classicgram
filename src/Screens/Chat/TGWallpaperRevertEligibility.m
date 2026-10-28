#import "TGWallpaperRevertEligibility.h"
#import "TGMessageModel.h"

NSNumber *TGWallpaperRevertTarget(NSDictionary *message, NSString *currentBackgroundId) {
	if (![message[@"kind"] isEqualToString:@"messageChatSetBackground"])
		return nil;
	if ([message[@"outgoing"] boolValue])
		return nil;
	if (TGMessageBackgroundOnlyForSelf(message))
		return nil;

	NSNumber *backgroundId = TGMessageBackgroundId(message);
	if (!backgroundId || !currentBackgroundId.length)
		return nil;
	if ([currentBackgroundId longLongValue] != [backgroundId longLongValue])
		return nil;

	NSNumber *oldId = TGMessageOldBackgroundId(message);
	if (oldId && [oldId longLongValue])
		return oldId;

	NSNumber *messageId = [message[@"id"] isKindOfClass:NSNumber.class] ? message[@"id"] : nil;
	if (!messageId || ![messageId longLongValue])
		return nil;
	return messageId;
}
