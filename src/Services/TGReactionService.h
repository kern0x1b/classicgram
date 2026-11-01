#import <Foundation/Foundation.h>

@interface TGReactionService : NSObject

+ (NSString *)savedMessagesTagLabelForEmoji:(NSString *)emoji inChat:(int64_t)chatId;

+ (id)addCustomEmojiResolvedObserver:(void (^)(void))handler;

@end

#import "TGReactionService+Facade.h"
