#import <Foundation/Foundation.h>

@class TDReactionType;
@class TDMessageInteractionInfo;
@class TDMessageEffect;

typedef NSString *_Nullable (^TGReactionEmojiLookup)(NSString *customEmojiId);

extern NSString *const TGReactionPlaceholder;

BOOL TGReactionIsCustom(TDReactionType *type);
NSString *_Nullable TGReactionCustomEmojiKey(TDReactionType *type);
NSString *TGReactionEmojiOf(TDReactionType *type, TGReactionEmojiLookup lookup);
NSArray *TGReactionChipsFromInfo(TDMessageInteractionInfo *info, TGReactionEmojiLookup emojiLookup, NSString *_Nullable (^savedTagLabel)(TDReactionType *type));
NSArray *TGReactionResolvedChips(NSArray *chips, TGReactionEmojiLookup lookup);
NSArray *TGReactionResolvedReactors(NSArray *reactors, TGReactionEmojiLookup lookup);
NSString *TGReactionEmojiOfMessageEffect(TDMessageEffect *effect);
