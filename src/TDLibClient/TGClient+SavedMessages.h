#import "TGClient.h"

@class TDError;
@class TDMessage;
@class TDSavedMessagesTag;
@class TDSavedMessagesTopic;
@class TDUpdate;

NS_ASSUME_NONNULL_BEGIN

extern NSString *const TGSavedMessagesTagsDidChangeNotification;
extern NSString *const TGSavedMessagesTagsTopicIdKey;

int64_t TGSavedOriginChatId(TDSavedMessagesTopic *topic);

@interface TGClient (SavedMessages)

#pragma mark - updates

- (void)applySavedMessagesUpdate:(TDUpdate *)update;

#pragma mark - topics list

- (void)loadSavedMessagesTopicsWithLimit:(NSInteger)limit
							  completion:(void (^_Nullable)(NSArray<TDSavedMessagesTopic *> *topics))completion;

- (NSArray<TDSavedMessagesTopic *> *)cachedSavedMessagesTopics;

- (nullable TDSavedMessagesTopic *)cachedSavedMessagesTopic:(int64_t)topicId;

- (NSString *)titleForSavedMessagesTopic:(TDSavedMessagesTopic *)topic;

- (NSString *)previewForSavedMessagesTopic:(TDSavedMessagesTopic *)topic;

- (NSString *)draftTextForSavedMessagesTopic:(TDSavedMessagesTopic *)topic;

- (NSInteger)savedMessagesTopicCount;

- (void)setSavedMessagesTopicsChangedHandler:(void (^ _Nullable)(void))handler;

- (void)resetSavedMessagesTopicsCache;

#pragma mark - topic history

#pragma mark - pinning topics

- (void)setSavedMessagesTopic:(int64_t)topicId
					   pinned:(BOOL)pinned
				   completion:(void (^ _Nullable)(BOOL ok))completion;

- (void)setPinnedSavedMessagesTopics:(NSArray *)topicIds
						  completion:(void (^ _Nullable)(BOOL ok))completion;

#pragma mark - deleting

- (void)deleteSavedMessagesTopic:(int64_t)topicId
					  completion:(void (^ _Nullable)(BOOL ok))completion;

- (void)deleteSavedMessagesTopic:(int64_t)topicId
					messagesFrom:(NSInteger)minDate
							  to:(NSInteger)maxDate
					  completion:(void (^ _Nullable)(BOOL ok))completion;

#pragma mark - tags

- (void)setSavedMessagesTagLabel:(NSString *)label
						forEmoji:(NSString *)emoji
					  completion:(void (^ _Nullable)(BOOL ok))completion;

- (void)setSavedMessagesTagLabel:(NSString *)label
				forCustomEmojiId:(long long)customEmojiId
					  completion:(void (^ _Nullable)(BOOL ok))completion;

- (nullable NSString *)cachedSavedMessagesTagLabelForEmoji:(nullable NSString *)emoji
											 customEmojiId:(int64_t)customEmojiId;

#pragma mark - pinned message inside Saved Messages

- (void)unpinAllMessagesInSavedTopic:(int64_t)topicId
						  completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

#pragma mark - per-topic drafts

- (void)setSavedMessagesTopic:(int64_t)topicId
					draftText:(NSString *)text
				   completion:(void (^ _Nullable)(BOOL ok))completion;

#pragma mark - links

#pragma mark - tags

- (void)savedMessagesTagsForTopic:(int64_t)topicId
					   completion:(void (^_Nullable)(NSArray<TDSavedMessagesTag *> *tags))completion;

- (void)searchSavedMessagesWithQuery:(NSString *)query
							tagEmoji:(NSString *)tagEmoji
					tagCustomEmojiId:(int64_t)tagCustomEmojiId
							 topicId:(int64_t)topicId
					   fromMessageId:(int64_t)fromMessageId
							   limit:(NSInteger)limit
						  completion:(void (^_Nullable)(NSArray<TDMessage *> *messages, int64_t nextFromMessageId))completion;

#pragma mark - account switch

- (void)resetSavedMessagesCachesForAccountSwitch;

@end

NS_ASSUME_NONNULL_END
