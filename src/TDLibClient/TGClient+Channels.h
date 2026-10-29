#import "TGClient.h"

NS_ASSUME_NONNULL_BEGIN

@class TDChatBoostLevelFeatures;
@class TDChatBoostSlot;
@class TDError;
@class TDStatisticalGraph;

@interface TGClient (Channels)

#pragma mark - Signatures

- (void)channelSignaturesForChat:(int64_t)chatId
					  completion:(void (^ _Nullable)(NSDictionary *_Nullable info, TDError *_Nullable error))completion;

- (void)setChannelSignaturesForChat:(int64_t)chatId
					   signMessages:(BOOL)sign
				 showAuthorProfiles:(BOOL)showAuthorProfiles
						 completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

#pragma mark - Discussion group

- (void)discussionGroupForChannel:(int64_t)chatId
					   completion:(void (^ _Nullable)(NSNumber *_Nullable linkedChatId, TDError *_Nullable error))completion;

- (void)suitableDiscussionChatsWithCompletion:(void (^ _Nullable)(NSArray *_Nullable chats, TDError *_Nullable error))completion;

- (void)setDiscussionGroup:(int64_t)discussionChatId
				forChannel:(int64_t)chatId
				completion:(void (^ _Nullable)(TDError *_Nullable error))completion;

- (void)isAllHistoryAvailableForChat:(int64_t)chatId
						  completion:(void (^ _Nullable)(BOOL available, TDError *_Nullable error))completion;

#pragma mark - Statistics

- (void)canGetStatisticsForChat:(int64_t)chatId
					 completion:(void (^ _Nullable)(BOOL canGet, TDError *_Nullable error))completion;

- (void)statisticsForChat:(int64_t)chatId
				   isDark:(BOOL)isDark
			   completion:(void (^ _Nullable)(NSDictionary *_Nullable stats, TDError *_Nullable error))completion;

- (void)statisticalGraphForChat:(int64_t)chatId
						  token:(NSString *)token
						zoomAtX:(int64_t)x
					 completion:(void (^_Nullable)(TDStatisticalGraph *_Nullable graph, TDError *_Nullable error))completion;

- (void)statisticsForMessage:(int64_t)messageId
					  inChat:(int64_t)chatId
					  isDark:(BOOL)isDark
				  completion:(void (^ _Nullable)(NSArray *_Nullable graphs, TDError *_Nullable error))completion;

- (void)publicForwardsOfMessage:(int64_t)messageId
						 inChat:(int64_t)chatId
						 offset:(NSString *_Nullable)offset
						  limit:(NSInteger)limit
					 completion:(void (^ _Nullable)(NSArray *_Nullable forwards, NSString *_Nullable nextOffset, TDError *_Nullable error))completion;

- (void)pollVoteStatisticsForMessage:(int64_t)messageId
							  inChat:(int64_t)chatId
							  isDark:(BOOL)isDark
						  completion:(void (^_Nullable)(TDStatisticalGraph *_Nullable graph, TDError *_Nullable error))completion;

#pragma mark - Boosts

- (void)boostStatusForChat:(int64_t)chatId
				completion:(void (^ _Nullable)(NSDictionary *_Nullable status, TDError *_Nullable error))completion;

- (void)channelBoostSlotsWithCompletion:(void (^_Nullable)(NSArray<TDChatBoostSlot *> *_Nullable slots, TDError *_Nullable error))completion;

- (void)boostChat:(int64_t)chatId
	  withSlotIds:(NSArray *)slotIds
	   completion:(void (^_Nullable)(NSArray<TDChatBoostSlot *> *_Nullable slots, TDError *_Nullable error))completion;

- (void)boostLinkForChat:(int64_t)chatId
			  completion:(void (^ _Nullable)(NSString *_Nullable link, BOOL isPublic, TDError *_Nullable error))completion;

- (void)resolveBoostLink:(NSString *)url
			  completion:(void (^ _Nullable)(NSNumber *_Nullable chatId, BOOL isPublic, TDError *_Nullable error))completion;

- (void)isChannelChat:(int64_t)chatId completion:(void (^ _Nullable)(BOOL isChannel, TDError *_Nullable error))completion;

- (void)boostsForChat:(int64_t)chatId
		onlyGiftCodes:(BOOL)onlyGiftCodes
			   offset:(NSString *)offset
				limit:(NSInteger)limit
		   completion:(void (^ _Nullable)(NSArray *_Nullable boosts, NSString *_Nullable nextOffset, NSInteger totalCount, TDError *_Nullable error))completion;

- (void)boostLevelFeaturesForChannel:(BOOL)isChannel
							   level:(NSInteger)level
						  completion:(void (^_Nullable)(TDChatBoostLevelFeatures *_Nullable features, TDError *_Nullable error))completion;

- (void)boostLevelFeatureTableForChannel:(BOOL)isChannel
							  completion:(void (^_Nullable)(NSArray<TDChatBoostLevelFeatures *> *_Nullable levels, NSDictionary *_Nullable minimums, TDError *_Nullable error))completion;

#pragma mark - similar channels

- (void)similarChatsForChat:(int64_t)chatId
				 completion:(void (^ _Nullable)(NSArray *_Nullable chats, NSInteger totalCount, TDError *_Nullable error))completion;

- (void)similarChatCountForChat:(int64_t)chatId
					 completion:(void (^ _Nullable)(NSInteger count, TDError *_Nullable error))completion;

- (void)openSimilarChat:(int64_t)openedChatId fromChat:(int64_t)chatId;

@end

NS_ASSUME_NONNULL_END
