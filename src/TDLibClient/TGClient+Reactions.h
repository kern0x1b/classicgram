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







- (void)setQuickReactionEmoji:(NSString *)emoji completion:(nullable void (^)(BOOL ok))completion;


#pragma mark - reading

extern NSString *const TGReactionCustomEmojiResolvedNotification;






- (void)reactionIconPathForEmoji:(NSString *)emoji
					  completion:(void (^ _Nullable)(NSString *path))completion;

- (void)reactionIconPathForCustomEmojiId:(NSString *)customEmojiId
							  completion:(void (^_Nullable)(NSString *path))completion;

#pragma mark - live chip updates


#pragma mark - unread reactions


- (void)unreadReactionsInChat:(int64_t)chatId
					 threadId:(int64_t)threadId
		  directMessagesTopic:(int64_t)directMessagesTopicId
				   savedTopic:(int64_t)savedTopicId
				fromMessageId:(int64_t)fromMessageId
						limit:(NSInteger)limit
				   completion:(void (^ _Nullable)(NSArray *messageIds))completion;

#pragma mark - moderation



- (void)deleteReactionsFromSender:(int64_t)senderId
						onMessage:(int64_t)messageId
						   inChat:(int64_t)chatId
					   completion:(nullable void (^)(BOOL ok))completion;


- (void)deleteAllRecentReactionsFromSender:(int64_t)senderId
									inChat:(int64_t)chatId
								completion:(nullable void (^)(BOOL ok))completion;


- (void)reportReactionsFromSender:(int64_t)senderId
						onMessage:(int64_t)messageId
						   inChat:(int64_t)chatId
					   completion:(nullable void (^)(BOOL ok))completion;

#pragma mark - chat settings


#pragma mark - message effects

- (void)availableMessageEffectsWithCompletion:(void (^ _Nullable)(NSArray *effects))completion;

- (void)messageEffect:(int64_t)effectId
		   completion:(void (^_Nullable)(TDMessageEffect *_Nullable effect))completion;

@end

NS_ASSUME_NONNULL_END
