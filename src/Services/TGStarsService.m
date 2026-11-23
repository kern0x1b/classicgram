#import "TDLib.h"
#import "TGClient.h"
#import "TGClient+Payments.h"
#import "TGStrings.h"
#import "TGStarsService.h"

static TDError *TGStarsAmountMissingError(void) {
	return [[TDError alloc] initWithCode:500 message:@"STAR_AMOUNT_MISSING"];
}

static BOOL TGStarsTransactionsHaveAmounts(TDStarTransactions *result) {
	if (!result.starAmount)
		return NO;
	for (TDStarTransaction *transaction in result.transactions) {
		if (!transaction.starAmount)
			return NO;
	}
	return YES;
}

@implementation TGStarsService

+ (void)disconnectAffiliateProgramWithUrl:(NSString *)url completion:(void (^)(TDConnectedAffiliateProgram *_Nullable result, TDError *_Nullable error))completion {
	[self disconnectAffiliateProgramWithAffiliate:[[TDAffiliateTypeCurrentUser alloc] init] url:url completion:completion];
}

+ (void)connectAffiliateProgramForBotWithUserId:(int64_t)botUserId completion:(void (^)(TDConnectedAffiliateProgram *_Nullable result, TDError *_Nullable error))completion {
	[self connectAffiliateProgramWithAffiliate:[[TDAffiliateTypeCurrentUser alloc] init] botUserId:botUserId completion:completion];
}

+ (void)connectedAffiliateProgramsWithCompletion:(void (^)(TDConnectedAffiliatePrograms *_Nullable result, TDError *_Nullable error))completion {
	[self connectedAffiliateProgramsWithAffiliate:[[TDAffiliateTypeCurrentUser alloc] init] offset:@"" limit:20 completion:completion];
}

+ (void)suggestedAffiliateProgramsWithCompletion:(void (^)(TDFoundAffiliatePrograms *_Nullable result, TDError *_Nullable error))completion {
	[self searchAffiliateProgramsWithAffiliate:[[TDAffiliateTypeCurrentUser alloc] init]
									 sortOrder:[[TDAffiliateProgramSortOrderProfitability alloc] init]
										offset:@""
										 limit:20
									completion:completion];
}

+ (void)clearSavedPaymentInfoWithCompletion:(void (^)(TDError *_Nullable error))completion {
	[self deleteSavedCredentialsWithCompletion:^(__unused TDOk *credentials, TDError *credentialsError) {
		[self deleteSavedOrderInfoWithCompletion:^(__unused TDOk *orderInfo, TDError *orderInfoError) {
			completion(credentialsError ?: orderInfoError);
		}];
	}];
}

+ (void)giftSettingsWithCompletion:(void (^)(TDGiftSettings *_Nullable settings, TDError *_Nullable error))completion {
	[self userFullInfoWithUserId:[[TGClient shared].me[@"id"] longLongValue] completion:^(TDUserFullInfo *full, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		completion(full.giftSettings, nil);
	}];
}

+ (void)setGiftSettings:(TDGiftSettings *)settings completion:(void (^)(TDGiftSettings *_Nullable settings, TDError *_Nullable error))completion {
	[self setGiftSettingsWithSettings:settings completion:^(TDOk *result, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		[self giftSettingsWithCompletion:completion];
	}];
}

+ (void)setNewChatPrivacyStarCount:(int64_t)starCount completion:(void (^)(TDError *_Nullable error))completion {
	[self newChatPrivacySettingsWithCompletion:^(TDNewChatPrivacySettings *current, TDError *error) {
		if (error != nil) {
			completion(error);
			return;
		}
		TDNewChatPrivacySettings *updated = [[TDNewChatPrivacySettings alloc] initWithAllowNewChatsFromUnknownUsers:current.allowNewChatsFromUnknownUsers incomingPaidMessageStarCount:starCount];
		[self setNewChatPrivacySettingsWithSettings:updated completion:^(TDOk *result, TDError *setError) {
			completion(setError);
		}];
	}];
}

+ (void)starSubscriptionsWithCompletion:(void (^)(TDStarSubscriptions *_Nullable result, TDError *_Nullable error))completion {
	[self starSubscriptionsWithOnlyExpiring:NO offset:@"" completion:^(TDStarSubscriptions *result, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		if (!result.starAmount) {
			completion(nil, TGStarsAmountMissingError());
			return;
		}
		[[TGClient shared] setCachedStarBalance:result.starAmount.starCount];
		completion(result, nil);
	}];
}

+ (void)starTransactionsWithDirection:(TDTransactionDirection *)direction offset:(NSString *)offset limit:(NSInteger)limit completion:(void (^)(TDStarTransactions *_Nullable result, TDError *_Nullable error))completion {
	TDMessageSender *owner = [[TDMessageSenderUser alloc] initWithUserId:[[TGClient shared].me[@"id"] longLongValue]];
	[self starTransactionsWithOwnerId:owner subscriptionId:@"" direction:direction offset:offset limit:(int32_t)limit completion:^(TDStarTransactions *result, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		if (!TGStarsTransactionsHaveAmounts(result)) {
			completion(nil, TGStarsAmountMissingError());
			return;
		}
		[[TGClient shared] setCachedStarBalance:result.starAmount.starCount];
		completion(result, nil);
	}];
}

+ (void)starBalanceWithCompletion:(void (^)(long long stars, TDError *_Nullable error))completion {
	[self starTransactionsWithDirection:nil offset:@"" limit:1 completion:^(TDStarTransactions *result, TDError *error) {
		if (error != nil) {
			completion(0, error);
			return;
		}
		completion(result.starAmount.starCount, nil);
	}];
}

+ (void)payStarsPaymentFormWithInputInvoice:(TDInputInvoice *)invoice formId:(int64_t)formId completion:(void (^)(TDError *_Nullable error))completion {
	[self sendPaymentFormWithInputInvoice:invoice paymentFormId:formId orderInfoId:@"" shippingOptionId:@"" credentials:nil tipAmount:0 completion:^(TDPaymentResult *result, TDError *error) {
		if (error != nil) {
			completion(error);
			return;
		}
		if (!result.success && !result.verificationUrl.length) {
			completion([[TDError alloc] initWithCode:500 message:TGStr_Login_UnknownError()]);
			return;
		}
		completion(nil);
	}];
}

+ (void)unlockPaidMediaInMessage:(int64_t)messageId inChat:(int64_t)chatId starCount:(long long)starCount completion:(void (^)(TDError *_Nullable error))completion {
	TDInputInvoice *invoice = [[TDInputInvoiceMessage alloc] initWithChatId:chatId messageId:messageId];
	[self paymentFormWithInputInvoice:invoice theme:nil completion:^(TDPaymentForm *form, TDError *error) {
		if (error != nil) {
			completion(error);
			return;
		}
		TDPaymentFormTypeStars *stars = [form.type isKindOfClass:TDPaymentFormTypeStars.class] ? (TDPaymentFormTypeStars *)form.type : nil;
		if (!stars || stars.starCount != starCount) {
			completion([[TDError alloc] initWithCode:500 message:TGStr_Login_UnknownError()]);
			return;
		}
		[self payStarsPaymentFormWithInputInvoice:invoice formId:form.identifier completion:completion];
	}];
}

@end
