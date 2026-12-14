#import <Foundation/Foundation.h>
#import "TGReactionChips.h"

@interface TGReactionService : NSObject

+ (TGReactionEmojiLookup)customEmojiLookup;

+ (NSString *)savedMessagesTagLabelForEmoji:(NSString *)emoji inChat:(int64_t)chatId;

+ (id)addCustomEmojiResolvedObserver:(void (^)(void))handler;

@end

#import "TGReactionService+Facade.h"
