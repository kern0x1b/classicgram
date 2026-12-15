#import "TGWallpaperRevertEligibility.h"
#import "TGMessageModel.h"
#import "TGMessagePresentation.h"

NSNumber *TGWallpaperRevertTarget(TGMessagePresentation *presented, NSString *currentBackgroundId) {
	NSDictionary *message = presented.flat;
	if (presented.kind != TDMessageContentKindMessageChatSetBackground)
		return nil;
	if (presented.message.isOutgoing)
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

	NSNumber *messageId = presented.messageId;
	if (!messageId || ![messageId longLongValue])
		return nil;
	return messageId;
}
