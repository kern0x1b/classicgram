#import <Foundation/Foundation.h>

@class TDReactionType;
@class TDMessageInteractionInfo;
@class TDMessageEffect;
@class TDSticker;

extern NSString *const TGReactionPlaceholder;

BOOL TGReactionIsCustom(TDReactionType *type);
NSString *TGReactionCustomEmojiKey(TDReactionType *type);
void TGReactionResolveCustomEmojiIcon(NSString *key, void (^completion)(TDSticker *icon));
NSString *TGReactionEmoji(TDReactionType *type);
NSArray *TGReactionChipsFromInfo(TDMessageInteractionInfo *info, int64_t chatId);

@interface TGReactionService : NSObject

+ (NSString *)savedMessagesTagLabelForEmoji:(NSString *)emoji inChat:(int64_t)chatId;

+ (id)addCustomEmojiResolvedObserver:(void (^)(void))handler;

+ (NSArray *)reactionChipsFromTypedInfo:(nullable TDMessageInteractionInfo *)info chatId:(int64_t)chatId;

+ (NSArray *)resolvedChips:(NSArray *)chips;

+ (NSArray *)resolvedReactors:(NSArray *)reactors;

+ (NSString *)reactionSummaryFromChips:(NSArray *)chips;

+ (NSString *)emojiOfMessageEffect:(nullable TDMessageEffect *)effect;

@end

#import "TGReactionService+Facade.h"
