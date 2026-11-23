#import "TGClient+ChatState.h"
#import "TGNotificationCatalog.h"
#import "TGStarBalanceDerivation.h"
#import "TGPreferences.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Payments.h"
#import "TGClient+Private.h"
#import "TGClient+TypedAnswer.h"
#import "TGPaymentsDerivation.h"
#import "TGAccountManager.h"
#import "TDLib.h"

static NSString *TGPayString(id value) {
	return [value isKindOfClass:NSString.class] ? value : @"";
}

static long long TGPayCachedStarBalance = 0;

@implementation TGClient (Payments)

#pragma mark - senders

- (void)tg_succeeds:(TDFunction *)function completion:(void (^)(BOOL ok))completion {
	[self sendFunction:function typedCompletion:^(__unused TDOk *ok, TDError *error) {
		if (completion)
			completion(error == nil);
	}];
}

#pragma mark - star balance

- (long long)cachedStarBalance {
	return TGPayCachedStarBalance;
}

- (void)resetStarBalanceCacheForAccountSwitch {
	TGPayCachedStarBalance = 0;
}

- (void)setCachedStarBalance:(long long)stars {
	TGPayCachedStarBalance = stars;
}

- (void)applyOwnedStarCountUpdate:(NSDictionary *)starAmount {
	long long stars = 0;
	int32_t nanos = 0;
	if (!TGStarBalanceFromAmount(starAmount, &stars, &nanos))
		return;
	TGPayCachedStarBalance = stars;
	[TGStarBalanceDidChange postObject:nil stars:stars nanos:nanos];
}

#pragma mark - star payment options

- (NSArray *)tg_starPaymentOptions:(NSArray<TDStarPaymentOption *> *)options {
	NSMutableArray *out = [NSMutableArray array];
	for (TDStarPaymentOption *option in options) {
		[out addObject:@{
			@"stars" : @(option.starCount),
			@"currency" : option.currency,
			@"amount" : @(option.amount),
			@"storeProductId" : option.storeProductId,
			@"isAdditional" : @(option.isAdditional),
		}];
	}
	return out;
}

- (void)tg_starPaymentOptionsFunction:(TDFunction *)function completion:(void (^)(NSArray *))completion {
	[self sendFunction:function typedCompletion:^(TDStarPaymentOptions *result, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion([NSArray array]);
			return;
		}
		completion([self tg_starPaymentOptions:result.options]);
	}];
}

- (void)starPaymentOptionsWithCompletion:(void (^)(NSArray *))completion {
	[self tg_starPaymentOptionsFunction:[[TDGetStarPaymentOptions alloc] init] completion:completion];
}

#pragma mark - paid reactions

static BOOL TGPaidReactionAnonymousDefaultLoaded = NO;
static BOOL TGPaidReactionAnonymousDefault = NO;

- (BOOL)defaultPaidReactionIsAnonymous {
	if (!TGPaidReactionAnonymousDefaultLoaded) {
		TGPaidReactionAnonymousDefault = [TGPreferences paidReactionAnonymousDefault];
		TGPaidReactionAnonymousDefaultLoaded = YES;
	}
	return TGPaidReactionAnonymousDefault;
}

- (void)setDefaultPaidReactionAnonymous:(BOOL)anonymous {
	TGPaidReactionAnonymousDefault = anonymous;
	TGPaidReactionAnonymousDefaultLoaded = YES;
	[TGPreferences setPaidReactionAnonymousDefault:anonymous];
}

- (void)resetPaidReactionDefaultCacheForAccountSwitch {
	TGPaidReactionAnonymousDefaultLoaded = NO;
	TGPaidReactionAnonymousDefault = NO;
}

- (void)applyServerDefaultPaidReactionType:(NSDictionary *)type {
	TDPaidReactionType *reaction = [TDPaidReactionType objectWithJSON:type];
	if (!reaction)
		return;
	switch (reaction.kind) {
		case TDPaidReactionTypeKindPaidReactionTypeAnonymous:
			[self setDefaultPaidReactionAnonymous:YES];
			break;
		case TDPaidReactionTypeKindPaidReactionTypeRegular:
			[self setDefaultPaidReactionAnonymous:NO];
			break;
		case TDPaidReactionTypeKindPaidReactionTypeChat:
		case TDPaidReactionTypeKindUnknown:
			break;
	}
}

- (void)addPaidReactionToMessage:(int64_t)messageId
						  inChat:(int64_t)chatId
					   starCount:(long long)starCount
					   anonymous:(BOOL)anonymous
					  completion:(void (^)(BOOL ok))completion {
	[self setDefaultPaidReactionAnonymous:anonymous];
	TDPaidReactionType *type = anonymous
		? (TDPaidReactionType *)[[TDPaidReactionTypeAnonymous alloc] init]
		: (TDPaidReactionType *)[[TDPaidReactionTypeRegular alloc] init];
	[self tg_succeeds:[[TDAddPendingPaidMessageReaction alloc] initWithChatId:chatId messageId:messageId starCount:starCount type:type]
		   completion:completion];
}

- (void)commitPaidReactionsOnMessage:(int64_t)messageId
							  inChat:(int64_t)chatId
						  completion:(void (^)(BOOL ok))completion {
	[self tg_succeeds:[[TDCommitPendingPaidMessageReactions alloc] initWithChatId:chatId messageId:messageId]
		   completion:completion];
}

- (void)paidReactionSendersInChat:(int64_t)chatId
					   completion:(void (^)(NSArray *))completion {
	[self sendFunction:[[TDGetChatAvailablePaidMessageReactionSenders alloc] initWithChatId:chatId]
		typedCompletion:^(TDMessageSenders *result, TDError *error) {
			if (!completion)
				return;
			NSMutableArray *out = [NSMutableArray array];
			for (TDMessageSender *sender in result.senders) {
				if ([sender isKindOfClass:TDMessageSenderUser.class]) {
					int64_t userId = ((TDMessageSenderUser *)sender).userId;
					[out addObject:@{
						@"id" : @(userId),
						@"name" : [self nameForUserId:userId] ?: TGStr_Contacts_UnknownName(),
						@"isChat" : @(NO),
					}];
					continue;
				}
				if (![sender isKindOfClass:TDMessageSenderChat.class])
					continue;
				int64_t senderChatId = ((TDMessageSenderChat *)sender).chatId;
				[out addObject:@{
					@"id" : @(senderChatId),
					@"name" : TGPayString([self chatForId:senderChatId].title),
					@"isChat" : @(YES),
				}];
			}
			completion(out);
		}];
}

@end
