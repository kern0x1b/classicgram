#import "TGClient.h"

@class TDError;

NS_ASSUME_NONNULL_BEGIN

@interface TGClient (Payments)

#pragma mark - star balance

- (long long)cachedStarBalance;

- (void)setCachedStarBalance:(long long)stars;

- (void)resetStarBalanceCacheForAccountSwitch;

- (void)applyOwnedStarCountUpdate:(NSDictionary *)starAmount;

- (void)starPaymentOptionsWithCompletion:(void (^ _Nullable)(NSArray *options))completion;

#pragma mark - paid (star) reactions

- (void)addPaidReactionToMessage:(int64_t)messageId
						  inChat:(int64_t)chatId
					   starCount:(long long)starCount
					   anonymous:(BOOL)anonymous
					  completion:(void (^ _Nullable)(BOOL ok))completion;
- (void)commitPaidReactionsOnMessage:(int64_t)messageId
							   inChat:(int64_t)chatId
						   completion:(void (^ _Nullable)(BOOL ok))completion;
- (BOOL)defaultPaidReactionIsAnonymous;
- (void)setDefaultPaidReactionAnonymous:(BOOL)anonymous;
- (void)applyServerDefaultPaidReactionType:(NSDictionary *)type;
- (void)resetPaidReactionDefaultCacheForAccountSwitch;

- (void)paidReactionSendersInChat:(int64_t)chatId
					   completion:(void (^ _Nullable)(NSArray *senders))completion;

@end

NS_ASSUME_NONNULL_END
