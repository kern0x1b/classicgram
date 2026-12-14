#import "TGClient.h"

NS_ASSUME_NONNULL_BEGIN

@class TDMessageEffect;
@class TDMessageInteractionInfo;
@class TGReactionAvailability;

@interface TGClient (Reactions)

+ (NSString *)displayEmojiForType:(TDReactionType *)type;

+ (NSString *)knownEmojiForCustomEmojiId:(NSString *)customEmojiId;

+ (NSArray *)reactionChipsFromTypedInfo:(TDMessageInteractionInfo *)info chatId:(int64_t)chatId;

#pragma mark - sending

#pragma mark - reading

extern NSString *const TGReactionCustomEmojiResolvedNotification;

- (void)reactionIconPathForEmoji:(NSString *)emoji
					  completion:(void (^ _Nullable)(NSString *path))completion;

- (void)reactionIconPathForCustomEmojiId:(NSString *)customEmojiId
							  completion:(void (^_Nullable)(NSString *path))completion;

#pragma mark - live chip updates

#pragma mark - unread reactions

#pragma mark - moderation

#pragma mark - chat settings

#pragma mark - message effects

- (void)availableMessageEffectsWithCompletion:(void (^ _Nullable)(NSArray *effects))completion;

- (void)messageEffect:(int64_t)effectId
		   completion:(void (^_Nullable)(TDMessageEffect *_Nullable effect))completion;

@end

NS_ASSUME_NONNULL_END
