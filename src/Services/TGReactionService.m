#import "TGClient+ChatManagement.h"
#import "TGNotificationCatalog.h"
#import "TGClient.h"
#import "TGReactionService.h"
#import "TGClient+Reactions.h"
#import "TGClient+SavedMessages.h"
#import "TGReactionModels.h"

@implementation TGReactionService

+ (NSString *)savedMessagesTagLabelForEmoji:(NSString *)emoji inChat:(int64_t)chatId {
	if (!chatId || chatId != [[TGClient shared] savedMessagesChatId])
		return nil;
	return [[TGClient shared] cachedSavedMessagesTagLabelForEmoji:emoji customEmojiId:0];
}

+ (id)addCustomEmojiResolvedObserver:(void (^)(void))handler {
	return [TGReactionCustomEmojiResolved observe:^{
		if (handler)
			handler();
	}];
}

@end
