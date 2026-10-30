#import "TGClient+ChatManagement.h"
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
	return [[NSNotificationCenter defaultCenter]
		addObserverForName:TGReactionCustomEmojiResolvedNotification
					object:nil
					 queue:nil
				usingBlock:^(NSNotification *note) {
					if (handler)
						handler();
				}];
}

@end
