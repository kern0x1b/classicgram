#import "TGClient+ChatState.h"
#import "TGStarBalanceDerivation.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Payments.h"
#import "TGClient+Private.h"
#import "TGClient+TypedAnswer.h"
#import "TGPaymentsDerivation.h"
#import "TGAccountManager.h"
#import "TDLib.h"

static NSDictionary *TGPayDict(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

static NSString *TGPayString(id value) {
	return [value isKindOfClass:NSString.class] ? value : @"";
}

static const int32_t TGPayFailureCode = 500;

static TDError *TGPayLocalFailure(NSString *message) {
	return [[TDError alloc] initWithCode:TGPayFailureCode message:message];
}

static NSString *TGPayErrorText(TDError *error) {
	return error.message.length ? error.message : nil;
}

static NSString *TGPayPlainText(id formattedText) {
	return TGPayString(TGPayDict(formattedText)[@"text"]);
}

static NSString *TGPayPlainTextOf(TDFormattedText *formattedText) {
	return formattedText.text ?: @"";
}

static NSNumber *TGPayStickerFileId(id sticker) {
	NSDictionary *file = TGPayDict(TGPayDict(sticker)[@"sticker"]);
	NSNumber *fileId = file[@"id"];
	return [fileId isKindOfClass:NSNumber.class] ? fileId : nil;
}

static NSNumber *TGPayStickerFileIdOf(TDSticker *sticker) {
	return sticker.sticker ? @(sticker.sticker.identifier) : nil;
}

static NSNumber *TGPayPhotoFileIdOf(TDPhoto *photo) {
	TDPhotoSize *best = nil;
	for (TDPhotoSize *size in photo.sizes) {
		if (!best || size.width > best.width)
			best = size;
	}
	return best.photo ? @(best.photo.identifier) : nil;
}

static int32_t TGPayRarityPerMille(TDUpgradedGiftAttributeRarity *rarity) {
	if (![rarity isKindOfClass:TDUpgradedGiftAttributeRarityPerMille.class])
		return 0;
	return ((TDUpgradedGiftAttributeRarityPerMille *)rarity).perMille;
}

static NSMutableDictionary *TGPayUniqueGiftRow(TDUpgradedGift *gift) {
	NSMutableDictionary *out = [NSMutableDictionary dictionary];
	[out setObject:@YES forKey:@"isUnique"];
	[out setObject:gift.title.length ? gift.title : @"Gift" forKey:@"title"];
	[out setObject:@0 forKey:@"starCount"];
	[out setObject:@0 forKey:@"upgradeStarCount"];
	[out setObject:gift.valueCurrency ?: @"" forKey:@"valueCurrency"];
	[out setObject:@(gift.valueAmount) forKey:@"valueAmount"];
	[out setObject:gift.name ?: @"" forKey:@"name"];
	[out setObject:@(gift.number) forKey:@"number"];
	NSNumber *modelSticker = TGPayStickerFileIdOf(gift.model.sticker);
	if (modelSticker)
		[out setObject:modelSticker forKey:@"stickerFileId"];
	if (gift.colors)
		[out setObject:@(gift.colors.identifier) forKey:@"giftColoursId"];
	return out;
}

static NSMutableDictionary *TGPayRegularGiftRow(TDGift *gift) {
	NSMutableDictionary *out = [NSMutableDictionary dictionary];
	[out setObject:@NO forKey:@"isUnique"];
	[out setObject:@"Gift" forKey:@"title"];
	[out setObject:@(gift.starCount) forKey:@"starCount"];
	[out setObject:@(gift.upgradeStarCount) forKey:@"upgradeStarCount"];
	NSNumber *stickerId = TGPayStickerFileIdOf(gift.sticker);
	if (stickerId)
		[out setObject:stickerId forKey:@"stickerFileId"];
	return out;
}

static NSMutableDictionary *TGPayBareGiftRow(TDUpgradedGift *gift, NSString *receivedGiftId) {
	NSMutableDictionary *out = TGPayUniqueGiftRow(gift);
	[out addEntriesFromDictionary:@{
		@"giftId" : receivedGiftId,
		@"sellStarCount" : @0,
		@"transferStarCount" : @0,
		@"nextTransferDate" : @0,
		@"prepaidUpgradeStarCount" : @0,
		@"date" : @0,
		@"isSaved" : @NO,
		@"isPinned" : @NO,
		@"isPrivate" : @NO,
		@"canUpgrade" : @NO,
		@"canTransfer" : @NO,
		@"text" : @"",
		@"senderId" : @0,
		@"senderIsChat" : @NO,
		@"senderName" : @"",
	}];
	return out;
}

static NSDictionary *TGPayAttributeRow(NSString *name, TDUpgradedGiftAttributeRarity *rarity, TDSticker *sticker) {
	NSMutableDictionary *row = [NSMutableDictionary dictionary];
	[row setObject:name ?: @"" forKey:@"name"];
	[row setObject:@(TGPayRarityPerMille(rarity)) forKey:@"rarity"];
	NSNumber *stickerId = TGPayStickerFileIdOf(sticker);
	if (stickerId)
		[row setObject:stickerId forKey:@"stickerFileId"];
	return row;
}

static NSDictionary *TGPayCollectionRow(TDGiftCollection *collection) {
	NSMutableDictionary *out = [NSMutableDictionary dictionary];
	[out setObject:@(collection.identifier) forKey:@"id"];
	[out setObject:collection.name ?: @"" forKey:@"name"];
	[out setObject:@(collection.giftCount) forKey:@"giftCount"];
	NSNumber *stickerId = TGPayStickerFileIdOf(collection.icon);
	if (stickerId)
		[out setObject:stickerId forKey:@"stickerFileId"];
	return out;
}

static long long TGPayCachedStarBalance = 0;

NSString *const TGStarBalanceDidChangeNotification = @"TGStarBalanceDidChangeNotification";

@implementation TGClient (Payments)

#pragma mark - senders

- (TDMessageSender *)tg_senderForUser:(int64_t)userId {
	return [[TDMessageSenderUser alloc] initWithUserId:userId];
}

- (TDMessageSender *)tg_senderForChat:(int64_t)chatId {
	return [[TDMessageSenderChat alloc] initWithChatId:chatId];
}

- (TDMessageSender *)tg_ownSender {
	return [self tg_senderForUser:[self.me[@"id"] longLongValue]];
}

- (void)tg_succeeds:(TDFunction *)function completion:(void (^)(BOOL ok))completion {
	[self sendFunction:function typedCompletion:^(__unused TDOk *ok, TDError *error) {
		if (completion)
			completion(error == nil);
	}];
}

- (void)tg_succeedsWithError:(TDFunction *)function completion:(void (^)(BOOL ok, NSString *error))completion {
	[self sendFunction:function typedCompletion:^(__unused TDOk *ok, TDError *error) {
		if (completion)
			completion(error == nil, TGPayErrorText(error));
	}];
}

#pragma mark - star balance

- (long long)cachedStarBalance {
	return TGPayCachedStarBalance;
}

- (void)resetStarBalanceCacheForAccountSwitch {
	TGPayCachedStarBalance = 0;
}

- (void)applyOwnedStarCountUpdate:(NSDictionary *)starAmount {
	long long stars = 0;
	int32_t nanos = 0;
	if (!TGStarBalanceFromAmount(starAmount, &stars, &nanos))
		return;
	TGPayCachedStarBalance = stars;
	[[NSNotificationCenter defaultCenter] postNotificationName:TGStarBalanceDidChangeNotification
														object:nil
													  userInfo:@{@"stars" : @(stars), @"nanos" : @(nanos)}];
}

- (void)starBalanceWithCompletion:(void (^)(long long, TDError *))completion {
	[self sendFunction:[[TDGetStarTransactions alloc] initWithOwnerId:[self tg_ownSender] subscriptionId:@"" direction:nil offset:@"" limit:1]
		typedCompletion:^(TDStarTransactions *result, TDError *error) {
			if (error != nil) {
				if (completion)
					completion(0, error);
				return;
			}
			long long stars = result.starAmount.starCount;
			TGPayCachedStarBalance = stars;
			if (completion)
				completion(stars, nil);
		}];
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

- (void)starGiftPaymentOptionsForUser:(int64_t)userId
						   completion:(void (^)(NSArray *))completion {
	[self tg_starPaymentOptionsFunction:[[TDGetStarGiftPaymentOptions alloc] initWithUserId:userId] completion:completion];
}

#pragma mark - star subscriptions

- (NSDictionary *)tg_flattenStarSubscription:(TDStarSubscription *)subscription {
	TDStarSubscriptionType *type = subscription.type;
	TDStarSubscriptionTypeBot *bot = [type isKindOfClass:TDStarSubscriptionTypeBot.class] ? (TDStarSubscriptionTypeBot *)type : nil;
	TDStarSubscriptionTypeChannel *channel = [type isKindOfClass:TDStarSubscriptionTypeChannel.class] ? (TDStarSubscriptionTypeChannel *)type : nil;
	return @{
		@"id" : subscription.identifier,
		@"chatId" : @(subscription.chatId),
		@"expirationDate" : @(subscription.expirationDate),
		@"isCanceled" : @(subscription.isCanceled),
		@"isExpiring" : @(subscription.isExpiring),
		@"canReuse" : @(channel.canReuse),
		@"period" : @(subscription.pricing.period),
		@"stars" : @(subscription.pricing.starCount),
		@"kind" : bot ? @"bot" : @"channel",
		@"title" : bot.title ?: @"",
		@"inviteLink" : channel.inviteLink ?: @"",
	};
}

- (void)starSubscriptionsOnlyExpiring:(BOOL)onlyExpiring
							   offset:(NSString *)offset
						   completion:(void (^)(NSDictionary *))completion {
	[self sendFunction:[[TDGetStarSubscriptions alloc] initWithOnlyExpiring:onlyExpiring offset:offset ?: @""]
		typedCompletion:^(TDStarSubscriptions *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil);
				return;
			}
			NSMutableArray *subscriptions = [NSMutableArray array];
			for (TDStarSubscription *subscription in result.subscriptions)
				[subscriptions addObject:[self tg_flattenStarSubscription:subscription]];
			long long balance = result.starAmount.starCount;
			TGPayCachedStarBalance = balance;
			completion(@{
				@"balance" : @(balance),
				@"balanceNanos" : @(result.starAmount.nanostarCount),
				@"requiredStars" : @(result.requiredStarCount),
				@"nextOffset" : result.nextOffset,
				@"subscriptions" : subscriptions,
			});
		}];
}

- (void)setStarSubscription:(NSString *)subscriptionId
				   canceled:(BOOL)canceled
				 completion:(void (^)(BOOL))completion {
	[self tg_succeeds:[[TDEditStarSubscription alloc] initWithSubscriptionId:subscriptionId ?: @"" isCanceled:canceled] completion:completion];
}

- (void)reuseStarSubscription:(NSString *)subscriptionId
				   completion:(void (^)(BOOL))completion {
	[self tg_succeeds:[[TDReuseStarSubscription alloc] initWithSubscriptionId:subscriptionId ?: @""] completion:completion];
}

#pragma mark - star transactions

- (NSDictionary *)tg_flattenTransaction:(TDStarTransaction *)transaction {
	NSDictionary *type = TGPayDict(transaction.rawJSON[@"type"]);
	NSString *shortType = TGPayShortType(transaction.type.typeName, @"starTransactionType");
	NSDictionary *product = TGPayDict(type[@"product_info"]);
	NSDictionary *gift = TGPayDict(type[@"gift"]);

	NSMutableDictionary *out = [NSMutableDictionary dictionary];
	[out setObject:transaction.identifier forKey:@"id"];
	[out setObject:@(transaction.date) forKey:@"date"];
	[out setObject:@(transaction.starAmount.starCount) forKey:@"stars"];
	[out setObject:@(transaction.starAmount.nanostarCount) forKey:@"starsNanos"];
	[out setObject:@(transaction.isRefund) forKey:@"isRefund"];
	[out setObject:shortType forKey:@"type"];

	TDRevenueWithdrawalState *withdrawalState = [TDRevenueWithdrawalState objectWithJSON:type[@"withdrawal_state"]];
	if (withdrawalState) {
		if (withdrawalState.kind == TDRevenueWithdrawalStateKindRevenueWithdrawalStateSucceeded)
			[out setObject:@"succeeded" forKey:@"withdrawalState"];
		else if (withdrawalState.kind == TDRevenueWithdrawalStateKindRevenueWithdrawalStateFailed)
			[out setObject:@"failed" forKey:@"withdrawalState"];
		else
			[out setObject:@"pending" forKey:@"withdrawalState"];
	}

	NSNumber *userId = type[@"user_id"];
	NSNumber *chatId = type[@"chat_id"];
	NSDictionary *owner = TGPayDict(type[@"owner_id"]) ?: TGPayDict(type[@"sender_id"]);
	if (owner) {
		if (owner[@"user_id"])
			userId = owner[@"user_id"];
		if (owner[@"chat_id"])
			chatId = owner[@"chat_id"];
	}
	[out setObject:[userId isKindOfClass:NSNumber.class] ? userId : @0 forKey:@"userId"];
	[out setObject:[chatId isKindOfClass:NSNumber.class] ? chatId : @0 forKey:@"chatId"];

	NSString *title = nil;
	if (product)
		title = TGPayString(product[@"title"]);
	else if (gift)
		title = TGPayString(gift[@"title"]);
	if (!title.length && [chatId isKindOfClass:NSNumber.class] && [chatId longLongValue])
		title = TGPayString(self.chatsById[chatId].title);
	if (!title.length && [userId isKindOfClass:NSNumber.class] && [userId longLongValue])
		title = [self nameForUserId:[userId longLongValue]];
	if (!title.length)
		title = TGPayHumanType(shortType);
	[out setObject:title forKey:@"title"];
	[out setObject:product ? TGPayPlainText(product[@"description"]) : @"" forKey:@"description"];

	TDPhoto *productPhoto = product ? [TDPhoto objectWithJSON:product[@"photo"]] : nil;
	NSNumber *photoId = productPhoto ? TGPayPhotoFileIdOf(productPhoto) : nil;
	if (!photoId)
		photoId = TGPayStickerFileId(type[@"sticker"] ?: gift[@"sticker"]);
	if (photoId)
		[out setObject:photoId forKey:@"photoFileId"];
	return out;
}

- (void)starTransactionsWithDirection:(NSString *)direction
							   offset:(NSString *)offset
								limit:(NSInteger)limit
						   completion:(void (^)(NSArray *, NSString *))completion {
	TDTransactionDirection *transactionDirection = nil;
	if ([direction isEqualToString:@"incoming"])
		transactionDirection = [[TDTransactionDirectionIncoming alloc] init];
	else if ([direction isEqualToString:@"outgoing"])
		transactionDirection = [[TDTransactionDirectionOutgoing alloc] init];
	TDGetStarTransactions *request = [[TDGetStarTransactions alloc] initWithOwnerId:[self tg_ownSender] subscriptionId:@"" direction:transactionDirection offset:offset ?: @"" limit:(int32_t)(limit > 0 ? limit : 30)];
	[self sendFunction:request typedCompletion:^(TDStarTransactions *result, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion([NSArray array], @"");
			return;
		}
		TGPayCachedStarBalance = result.starAmount.starCount;
		NSMutableArray *out = [NSMutableArray array];
		for (TDStarTransaction *transaction in result.transactions)
			[out addObject:[self tg_flattenTransaction:transaction]];
		completion(out, result.nextOffset);
	}];
}

#pragma mark - payment forms

- (NSArray *)tg_priceParts:(NSArray<TDLabeledPricePart *> *)parts {
	NSMutableArray *out = [NSMutableArray array];
	for (TDLabeledPricePart *part in parts) {
		[out addObject:@{
			@"label" : part.label,
			@"amount" : @(part.amount),
		}];
	}
	return out;
}

- (NSDictionary *)tg_flattenOrderInfo:(TDOrderInfo *)info {
	TDAddress *address = info.shippingAddress;
	return @{
		@"name" : info.name,
		@"phone" : info.phoneNumber,
		@"email" : info.emailAddress,
		@"countryCode" : address.countryCode ?: @"",
		@"state" : address.state ?: @"",
		@"city" : address.city ?: @"",
		@"street1" : address.streetLine1 ?: @"",
		@"street2" : address.streetLine2 ?: @"",
		@"postalCode" : address.postalCode ?: @"",
	};
}

- (NSDictionary *)tg_flattenForm:(TDPaymentForm *)form inputInvoice:(TDInputInvoice *)inputInvoice {
	TDProductInfo *product = form.productInfo;
	TDPaymentFormTypeStars *stars = [form.type isKindOfClass:TDPaymentFormTypeStars.class] ? (TDPaymentFormTypeStars *)form.type : nil;
	TDPaymentFormTypeRegular *regular = [form.type isKindOfClass:TDPaymentFormTypeRegular.class] ? (TDPaymentFormTypeRegular *)form.type : nil;

	NSMutableDictionary *out = [NSMutableDictionary dictionary];
	[out setObject:@(form.identifier) forKey:@"formId"];
	[out setObject:@(stars != nil) forKey:@"isStars"];
	[out setObject:@(form.sellerBotUserId) forKey:@"sellerBotUserId"];
	[out setObject:product.title ?: @"" forKey:@"title"];
	[out setObject:TGPayPlainTextOf(product.descriptionValue) forKey:@"description"];
	[out setObject:inputInvoice forKey:@"invoice"];
	NSNumber *photoId = TGPayPhotoFileIdOf(product.photo);
	if (photoId)
		[out setObject:photoId forKey:@"photoFileId"];

	if (stars) {
		[out setObject:@(stars.starCount) forKey:@"starCount"];
		return out;
	}

	TDInvoice *invoice = regular.invoice;
	NSArray *parts = [self tg_priceParts:invoice.priceParts];
	long long total = 0;
	for (NSDictionary *part in parts)
		total += [part[@"amount"] longLongValue];

	[out setObject:invoice.currency ?: @"" forKey:@"currency"];
	[out setObject:parts forKey:@"priceParts"];
	[out setObject:@(total) forKey:@"totalAmount"];
	[out setObject:@(invoice.maxTipAmount) forKey:@"maxTipAmount"];
	[out setObject:invoice.suggestedTipAmounts ?: [NSArray array] forKey:@"suggestedTips"];
	[out setObject:@(invoice.needName) forKey:@"needsName"];
	[out setObject:@(invoice.needPhoneNumber) forKey:@"needsPhone"];
	[out setObject:@(invoice.needEmailAddress) forKey:@"needsEmail"];
	[out setObject:@(invoice.needShippingAddress) forKey:@"needsShippingAddress"];
	[out setObject:@(invoice.isFlexible) forKey:@"isFlexible"];
	[out setObject:@(regular.canSaveCredentials) forKey:@"canSaveCredentials"];
	[out setObject:@(regular.needPassword) forKey:@"needsPassword"];

	TDPaymentProvider *provider = regular.paymentProvider;
	[out setObject:provider.typeName ?: @"" forKey:@"providerType"];
	if ([provider isKindOfClass:TDPaymentProviderOther.class])
		[out setObject:((TDPaymentProviderOther *)provider).url forKey:@"providerUrl"];

	NSMutableArray *saved = [NSMutableArray array];
	for (TDSavedCredentials *credentials in regular.savedCredentials) {
		[saved addObject:@{
			@"id" : credentials.identifier,
			@"title" : credentials.title,
		}];
	}
	[out setObject:saved forKey:@"savedCredentials"];

	if (regular.savedOrderInfo)
		[out setObject:[self tg_flattenOrderInfo:regular.savedOrderInfo] forKey:@"savedOrderInfo"];
	return out;
}

- (void)tg_paymentFormForInvoice:(TDInputInvoice *)inputInvoice
					  completion:(void (^)(NSDictionary *, TDError *))completion {
	[self sendFunction:[[TDGetPaymentForm alloc] initWithInputInvoice:inputInvoice theme:nil]
		typedCompletion:^(TDPaymentForm *form, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion([self tg_flattenForm:form inputInvoice:inputInvoice], nil);
		}];
}

- (void)paymentFormForMessage:(int64_t)messageId
					   inChat:(int64_t)chatId
				   completion:(void (^)(NSDictionary *, TDError *))completion {
	[self tg_paymentFormForInvoice:[[TDInputInvoiceMessage alloc] initWithChatId:chatId messageId:messageId]
						completion:completion];
}

- (void)paymentFormForInvoiceName:(NSString *)name
					   completion:(void (^)(NSDictionary *, TDError *))completion {
	[self tg_paymentFormForInvoice:[[TDInputInvoiceName alloc] initWithName:name ?: @""]
						completion:completion];
}

- (void)paymentFormForPremiumGiftToUser:(int64_t)userId
							   currency:(NSString *)currency
								 amount:(long long)amount
							 monthCount:(NSInteger)monthCount
								   text:(NSString *)text
							 completion:(void (^)(NSDictionary *, TDError *))completion {
	TDFormattedText *formatted = [[TDFormattedText alloc] initWithText:text ?: @"" entities:[NSArray array]];
	TDTelegramPaymentPurposePremiumGift *purpose = [[TDTelegramPaymentPurposePremiumGift alloc] initWithCurrency:currency ?: @"" amount:amount userId:userId monthCount:(int32_t)monthCount text:formatted];
	[self tg_paymentFormForInvoice:[[TDInputInvoiceTelegram alloc] initWithPurpose:purpose]
						completion:completion];
}

- (void)tg_sendPaymentForm:(NSDictionary *)form
			   credentials:(TDInputCredentials *)credentials
			   orderInfoId:(NSString *)orderInfoId
		  shippingOptionId:(NSString *)shippingOptionId
				 tipAmount:(long long)tipAmount
				completion:(void (^)(NSString *, TDError *))completion {
	TDInputInvoice *inputInvoice = form[@"invoice"];
	if (![inputInvoice isKindOfClass:TDInputInvoice.class]) {
		if (completion)
			completion(nil, TGPayLocalFailure(TGStr_Login_UnknownError()));
		return;
	}
	[self sendFunction:[[TDSendPaymentForm alloc] initWithInputInvoice:inputInvoice paymentFormId:[form[@"formId"] longLongValue] orderInfoId:orderInfoId ?: @"" shippingOptionId:shippingOptionId ?: @"" credentials:credentials tipAmount:tipAmount]
		typedCompletion:^(TDPaymentResult *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			NSString *url = result.verificationUrl;
			if (!result.success && !url.length) {
				completion(nil, TGPayLocalFailure(TGStr_Login_UnknownError()));
				return;
			}
			completion(url.length ? url : nil, nil);
		}];
}

- (void)payStarsPaymentForm:(NSDictionary *)form completion:(void (^)(TDError *))completion {
	[self tg_sendPaymentForm:form
				 credentials:nil
				 orderInfoId:nil
			shippingOptionId:nil
				   tipAmount:0
				  completion:^(NSString *url, TDError *error) {
					  if (completion)
						  completion(error);
				  }];
}

- (void)unlockPaidMediaInMessage:(int64_t)messageId
						  inChat:(int64_t)chatId
					  completion:(void (^)(TDError *))completion {
	[self paymentFormForMessage:messageId inChat:chatId completion:^(NSDictionary *form, TDError *error) {
		if (error != nil) {
			if (completion)
				completion(error);
			return;
		}
		[self payStarsPaymentForm:form completion:completion];
	}];
}

- (void)paymentReceiptForMessage:(int64_t)messageId
						  inChat:(int64_t)chatId
					  completion:(void (^)(NSDictionary *))completion {
	[self sendFunction:[[TDGetPaymentReceipt alloc] initWithChatId:chatId messageId:messageId]
		typedCompletion:^(TDPaymentReceipt *receipt, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil);
				return;
			}
			TDProductInfo *product = receipt.productInfo;
			TDPaymentReceiptTypeStars *stars = [receipt.type isKindOfClass:TDPaymentReceiptTypeStars.class] ? (TDPaymentReceiptTypeStars *)receipt.type : nil;
			TDPaymentReceiptTypeRegular *regular = [receipt.type isKindOfClass:TDPaymentReceiptTypeRegular.class] ? (TDPaymentReceiptTypeRegular *)receipt.type : nil;

			NSMutableDictionary *out = [NSMutableDictionary dictionary];
			[out setObject:@(receipt.date) forKey:@"date"];
			[out setObject:@(receipt.sellerBotUserId) forKey:@"sellerBotUserId"];
			[out setObject:product.title ?: @"" forKey:@"title"];
			[out setObject:TGPayPlainTextOf(product.descriptionValue) forKey:@"description"];
			[out setObject:@(stars != nil) forKey:@"isStars"];
			NSNumber *photoId = TGPayPhotoFileIdOf(product.photo);
			if (photoId)
				[out setObject:photoId forKey:@"photoFileId"];

			if (stars) {
				[out setObject:@(stars.starCount) forKey:@"starCount"];
				[out setObject:stars.transactionId forKey:@"transactionId"];
				completion(out);
				return;
			}

			TDInvoice *invoice = regular.invoice;
			NSArray *parts = [self tg_priceParts:invoice.priceParts];
			long long total = 0;
			for (NSDictionary *part in parts)
				total += [part[@"amount"] longLongValue];
			[out setObject:invoice.currency ?: @"" forKey:@"currency"];
			[out setObject:parts forKey:@"priceParts"];
			[out setObject:@(total + regular.tipAmount) forKey:@"totalAmount"];
			[out setObject:@(regular.tipAmount) forKey:@"tipAmount"];
			[out setObject:regular.credentialsTitle ?: @"" forKey:@"credentialsTitle"];
			if (regular.shippingOption)
				[out setObject:regular.shippingOption.title forKey:@"shippingOption"];
			completion(out);
		}];
}

- (void)clearSavedPaymentInfoWithCompletion:(void (^)(BOOL))completion {
	[self tg_succeeds:[[TDDeleteSavedCredentials alloc] init] completion:^(BOOL okCredentials) {
		[self tg_succeeds:[[TDDeleteSavedOrderInfo alloc] init] completion:^(BOOL okOrderInfo) {
			if (completion)
				completion(okCredentials && okOrderInfo);
		}];
	}];
}

#pragma mark - gift catalogue

- (void)availableGiftsWithCompletion:(void (^)(NSArray *))completion {
	[self sendFunction:[[TDGetAvailableGifts alloc] init] typedCompletion:^(TDAvailableGifts *result, TDError *error) {
		if (!completion)
			return;
		NSMutableArray *out = [NSMutableArray array];
		for (TDAvailableGift *available in result.gifts) {
			TDGift *gift = available.gift;
			if (!gift)
				continue;
			NSMutableDictionary *row = [NSMutableDictionary dictionary];
			[row setObject:@(gift.identifier) forKey:@"id"];
			[row setObject:available.title.length ? available.title : @"Gift" forKey:@"title"];
			[row setObject:@(gift.starCount) forKey:@"starCount"];
			[row setObject:@(gift.upgradeStarCount) forKey:@"upgradeStarCount"];
			[row setObject:@(gift.isPremium) forKey:@"isPremium"];
			[row setObject:@(gift.isForBirthday) forKey:@"isForBirthday"];
			[row setObject:@(available.resaleCount) forKey:@"resaleCount"];
			[row setObject:@(available.minResaleStarCount) forKey:@"minResaleStarCount"];
			[row setObject:gift.sticker.emoji ?: @"" forKey:@"emoji"];
			NSNumber *stickerId = TGPayStickerFileIdOf(gift.sticker);
			if (stickerId)
				[row setObject:stickerId forKey:@"stickerFileId"];
			[out addObject:row];
		}
		completion(out);
	}];
}

- (void)tg_sendGiftWithId:(long long)giftId
					owner:(TDMessageSender *)owner
					 text:(NSString *)text
				isPrivate:(BOOL)isPrivate
			payForUpgrade:(BOOL)payForUpgrade
			   completion:(void (^)(BOOL ok, NSString *error))completion {
	TDFormattedText *formatted = [[TDFormattedText alloc] initWithText:text ?: @"" entities:[NSArray array]];
	[self tg_succeedsWithError:[[TDSendGift alloc] initWithGiftId:giftId ownerId:owner text:formatted isPrivate:isPrivate payForUpgrade:payForUpgrade]
					completion:completion];
}

- (void)sendGiftWithId:(long long)giftId
				toUser:(int64_t)userId
				  text:(NSString *)text
			 isPrivate:(BOOL)isPrivate
		 payForUpgrade:(BOOL)payForUpgrade
			completion:(void (^)(BOOL, NSString *))completion {
	[self tg_sendGiftWithId:giftId
					  owner:[self tg_senderForUser:userId]
					   text:text
				  isPrivate:isPrivate
			  payForUpgrade:payForUpgrade
				 completion:completion];
}

- (void)sendGiftWithId:(long long)giftId
				toChat:(int64_t)chatId
				  text:(NSString *)text
			 isPrivate:(BOOL)isPrivate
		 payForUpgrade:(BOOL)payForUpgrade
			completion:(void (^)(BOOL, NSString *))completion {
	[self tg_sendGiftWithId:giftId
					  owner:[self tg_senderForChat:chatId]
					   text:text
				  isPrivate:isPrivate
			  payForUpgrade:payForUpgrade
				 completion:completion];
}

#pragma mark - received gifts

- (NSString *)tg_senderNameForId:(int64_t)senderId isChat:(BOOL)isChat {
	if (senderId == 0)
		return @"";
	NSString *name = isChat
		? TGPayString([self chatForId:senderId].title)
		: [self nameForUserId:senderId];
	return name ?: @"";
}

- (NSDictionary *)tg_flattenReceivedGift:(TDReceivedGift *)received {
	TDSentGift *sent = received.gift;
	NSMutableDictionary *out = [sent isKindOfClass:TDSentGiftUpgraded.class]
		? TGPayUniqueGiftRow(((TDSentGiftUpgraded *)sent).gift)
		: TGPayRegularGiftRow([sent isKindOfClass:TDSentGiftRegular.class] ? ((TDSentGiftRegular *)sent).gift : nil);
	[out setObject:received.receivedGiftId forKey:@"giftId"];
	[out setObject:@(received.sellStarCount) forKey:@"sellStarCount"];
	[out setObject:@(received.transferStarCount) forKey:@"transferStarCount"];
	[out setObject:@(received.nextTransferDate) forKey:@"nextTransferDate"];
	[out setObject:@(received.prepaidUpgradeStarCount) forKey:@"prepaidUpgradeStarCount"];
	[out setObject:@(received.date) forKey:@"date"];
	[out setObject:@(received.isSaved) forKey:@"isSaved"];
	[out setObject:@(received.isPinned) forKey:@"isPinned"];
	[out setObject:@(received.isPrivate) forKey:@"isPrivate"];
	[out setObject:@(received.canBeUpgraded) forKey:@"canUpgrade"];
	[out setObject:@(received.canBeTransferred) forKey:@"canTransfer"];
	[out setObject:TGPayPlainTextOf(received.text) forKey:@"text"];

	BOOL senderIsChat = [received.senderId isKindOfClass:TDMessageSenderChat.class];
	int64_t senderId = 0;
	if (senderIsChat)
		senderId = ((TDMessageSenderChat *)received.senderId).chatId;
	else if ([received.senderId isKindOfClass:TDMessageSenderUser.class])
		senderId = ((TDMessageSenderUser *)received.senderId).userId;
	[out setObject:@(senderId) forKey:@"senderId"];
	[out setObject:@(senderIsChat) forKey:@"senderIsChat"];
	[out setObject:[self tg_senderNameForId:senderId isChat:senderIsChat] forKey:@"senderName"];
	return out;
}

- (void)tg_receivedGiftsForOwner:(TDMessageSender *)owner
					collectionId:(int32_t)collectionId
						  offset:(NSString *)offset
						   limit:(NSInteger)limit
					  completion:(void (^)(NSArray *, NSString *, NSInteger, BOOL))completion {
	[self sendFunction:[[TDGetReceivedGifts alloc] initWithBusinessConnectionId:@"" ownerId:owner collectionId:collectionId excludeUnsaved:NO excludeSaved:NO excludeUnlimited:NO excludeUpgradable:NO excludeNonUpgradable:NO excludeUpgraded:NO excludeWithoutColors:NO excludeHosted:NO sortByPrice:NO offset:offset ?: @"" limit:(int32_t)(limit > 0 ? limit : 30)]
		typedCompletion:^(TDReceivedGifts *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion([NSArray array], @"", 0, NO);
				return;
			}
			NSMutableArray *out = [NSMutableArray array];
			for (TDReceivedGift *received in result.gifts)
				[out addObject:[self tg_flattenReceivedGift:received]];
			completion(out, result.nextOffset, result.totalCount, result.areNotificationsEnabled);
		}];
}

- (void)receivedGiftsForUser:(int64_t)userId
				collectionId:(int32_t)collectionId
					  offset:(NSString *)offset
					   limit:(NSInteger)limit
				  completion:(void (^)(NSArray *, NSString *, NSInteger))completion {
	[self tg_receivedGiftsForOwner:[self tg_senderForUser:userId]
					  collectionId:collectionId
							offset:offset
							 limit:limit
						completion:^(NSArray *gifts, NSString *nextOffset, NSInteger total, BOOL notificationsEnabled) {
							(void)notificationsEnabled;
							if (completion)
								completion(gifts, nextOffset, total);
						}];
}

- (void)receivedGiftsForChat:(int64_t)chatId
				collectionId:(int32_t)collectionId
					  offset:(NSString *)offset
					   limit:(NSInteger)limit
				  completion:(void (^)(NSArray *, NSString *, NSInteger))completion {
	[self tg_receivedGiftsForOwner:[self tg_senderForChat:chatId]
					  collectionId:collectionId
							offset:offset
							 limit:limit
						completion:^(NSArray *gifts, NSString *nextOffset, NSInteger total, BOOL notificationsEnabled) {
							(void)notificationsEnabled;
							if (completion)
								completion(gifts, nextOffset, total);
						}];
}

- (void)chatGiftNotificationsEnabledForChat:(int64_t)chatId
								 completion:(void (^)(BOOL enabled))completion {
	[self tg_receivedGiftsForOwner:[self tg_senderForChat:chatId]
					  collectionId:0
							offset:@""
							 limit:1
						completion:^(NSArray *gifts, NSString *nextOffset, NSInteger total, BOOL notificationsEnabled) {
							(void)gifts;
							(void)nextOffset;
							(void)total;
							if (completion)
								completion(notificationsEnabled);
						}];
}

- (void)receivedGiftWithId:(NSString *)giftId
				completion:(void (^)(NSDictionary *))completion {
	[self sendFunction:[[TDGetReceivedGift alloc] initWithReceivedGiftId:giftId ?: @""]
		typedCompletion:^(TDReceivedGift *received, TDError *error) {
			if (!completion)
				return;
			completion(error ? nil : [self tg_flattenReceivedGift:received]);
		}];
}

- (void)setReceivedGift:(NSString *)giftId
				  saved:(BOOL)saved
			 completion:(void (^)(BOOL ok, NSString *error))completion {
	[self tg_succeedsWithError:[[TDToggleGiftIsSaved alloc] initWithReceivedGiftId:giftId ?: @"" isSaved:saved]
					completion:completion];
}

- (void)sellReceivedGift:(NSString *)giftId completion:(void (^)(BOOL, NSString *))completion {
	[self tg_succeedsWithError:[[TDSellGift alloc] initWithBusinessConnectionId:@"" receivedGiftId:giftId ?: @""]
					completion:completion];
}

- (void)setPinnedGiftIds:(NSArray *)giftIds
			  completion:(void (^)(BOOL ok, NSString *error))completion {
	[self tg_succeedsWithError:[[TDSetPinnedGifts alloc] initWithOwnerId:[self tg_ownSender] receivedGiftIds:giftIds ?: [NSArray array]]
					completion:completion];
}

- (void)tg_accumulatePinnedGiftIdsForOwner:(TDMessageSender *)owner
									offset:(NSString *)offset
							   accumulated:(NSMutableArray<NSString *> *)accumulated
								completion:(void (^)(NSArray<NSString *> *pinnedGiftIds))completion {
	[self tg_receivedGiftsForOwner:owner
					  collectionId:0
							offset:offset
							 limit:100
						completion:^(NSArray *gifts, NSString *nextOffset, NSInteger total, BOOL notificationsEnabled) {
							(void)total;
							(void)notificationsEnabled;
							for (NSDictionary *gift in gifts) {
								if (![gift[@"isPinned"] boolValue])
									continue;
								NSString *giftId = gift[@"giftId"];
								if ([giftId isKindOfClass:[NSString class]] && giftId.length)
									[accumulated addObject:giftId];
							}
							if (nextOffset.length) {
								[self tg_accumulatePinnedGiftIdsForOwner:owner
																  offset:nextOffset
															 accumulated:accumulated
															  completion:completion];
								return;
							}
							if (completion)
								completion([accumulated copy]);
						}];
}

- (void)pinnedGiftIdsForCurrentUserWithCompletion:(void (^)(NSArray<NSString *> *pinnedGiftIds))completion {
	[self tg_accumulatePinnedGiftIdsForOwner:[self tg_ownSender]
									  offset:@""
								 accumulated:[NSMutableArray array]
								  completion:completion];
}

- (void)setChat:(int64_t)chatId
	giftNotificationsEnabled:(BOOL)enabled
				  completion:(void (^)(BOOL ok, NSString *error))completion {
	[self tg_succeedsWithError:[[TDToggleChatGiftNotifications alloc] initWithChatId:chatId areEnabled:enabled]
					completion:completion];
}

- (void)giftSettingsWithCompletion:(void (^)(NSDictionary *))completion {
	[self sendFunction:[[TDGetUserFullInfo alloc] initWithUserId:[self.me[@"id"] longLongValue]]
		typedCompletion:^(TDUserFullInfo *full, TDError *error) {
			if (!completion)
				return;
			TDGiftSettings *settings = full.giftSettings;
			TDAcceptedGiftTypes *accepted = settings.acceptedGiftTypes;
			completion(@{
				@"showGiftButton" : @(settings.showGiftButton),
				@"unlimited" : @(accepted.unlimitedGifts),
				@"limited" : @(accepted.limitedGifts),
				@"upgraded" : @(accepted.upgradedGifts),
				@"fromChannels" : @(accepted.giftsFromChannels),
				@"premiumSubscription" : @(accepted.premiumSubscription),
			});
		}];
}

- (void)setGiftSettings:(NSDictionary *)settings
			 completion:(void (^)(BOOL ok, NSString *error))completion {
	TDAcceptedGiftTypes *accepted = [[TDAcceptedGiftTypes alloc] initWithUnlimitedGifts:[settings[@"unlimited"] boolValue]
																		   limitedGifts:[settings[@"limited"] boolValue]
																		  upgradedGifts:[settings[@"upgraded"] boolValue]
																	  giftsFromChannels:[settings[@"fromChannels"] boolValue]
																	premiumSubscription:[settings[@"premiumSubscription"] boolValue]];
	TDGiftSettings *giftSettings = [[TDGiftSettings alloc] initWithShowGiftButton:[settings[@"showGiftButton"] boolValue] acceptedGiftTypes:accepted];
	[self tg_succeedsWithError:[[TDSetGiftSettings alloc] initWithSettings:giftSettings]
					completion:completion];
}

#pragma mark - unique gifts

- (long long)tg_effectiveUpgradeStarCountForPreview:(TDGiftUpgradePreview *)preview {
	NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
	long long effective = 0;
	NSTimeInterval effectiveDate = -1;
	BOOL found = NO;
	NSArray<TDGiftUpgradePrice *> *series = [preview.prices arrayByAddingObjectsFromArray:preview.nextPrices];
	for (TDGiftUpgradePrice *price in series) {
		NSTimeInterval date = price.date;
		if (date <= now && date >= effectiveDate) {
			effective = price.starCount;
			effectiveDate = date;
			found = YES;
		}
	}
	if (found)
		return effective;
	return preview.prices.firstObject.starCount;
}

- (void)giftUpgradePreviewForGiftId:(long long)giftId
						 completion:(void (^)(NSDictionary *))completion {
	[self sendFunction:[[TDGetGiftUpgradePreview alloc] initWithRegularGiftId:giftId]
		typedCompletion:^(TDGiftUpgradePreview *preview, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil);
				return;
			}
			NSMutableArray *models = [NSMutableArray array];
			for (TDUpgradedGiftModel *model in preview.models)
				[models addObject:TGPayAttributeRow(model.name, model.rarity, model.sticker)];
			NSMutableArray *symbols = [NSMutableArray array];
			for (TDUpgradedGiftSymbol *symbol in preview.symbols)
				[symbols addObject:TGPayAttributeRow(symbol.name, symbol.rarity, symbol.sticker)];
			NSMutableArray *backdrops = [NSMutableArray array];
			for (TDUpgradedGiftBackdrop *backdrop in preview.backdrops)
				[backdrops addObject:TGPayAttributeRow(backdrop.name, backdrop.rarity, nil)];
			completion(@{
				@"models" : models,
				@"symbols" : symbols,
				@"backdrops" : backdrops,
				@"starCount" : @([self tg_effectiveUpgradeStarCountForPreview:preview]),
			});
		}];
}

- (void)upgradeReceivedGift:(NSString *)giftId
		keepOriginalDetails:(BOOL)keepOriginalDetails
				  starCount:(long long)starCount
				 completion:(void (^)(NSDictionary *gift, NSString *error))completion {
	[self sendFunction:[[TDUpgradeGift alloc] initWithBusinessConnectionId:@"" receivedGiftId:giftId ?: @"" keepOriginalDetails:keepOriginalDetails starCount:starCount]
		typedCompletion:^(TDUpgradeGiftResult *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, TGPayErrorText(error));
				return;
			}
			NSMutableDictionary *row = TGPayBareGiftRow(result.gift, result.receivedGiftId);
			[row setObject:@(result.isSaved) forKey:@"isSaved"];
			[row setObject:@(result.canBeTransferred) forKey:@"canTransfer"];
			[row setObject:@(result.transferStarCount) forKey:@"transferStarCount"];
			completion(row, nil);
		}];
}

- (void)transferReceivedGift:(NSString *)giftId
					  toUser:(int64_t)userId
				   starCount:(long long)starCount
				  completion:(void (^)(BOOL, NSString *))completion {
	[self tg_succeedsWithError:[[TDTransferGift alloc] initWithBusinessConnectionId:@"" receivedGiftId:giftId ?: @"" tdNewOwnerId:[self tg_senderForUser:userId] starCount:starCount]
					completion:completion];
}

#pragma mark - resale

- (void)giftsForResaleWithGiftId:(long long)giftId
						  offset:(NSString *)offset
						   limit:(NSInteger)limit
					  completion:(void (^)(NSArray *, NSString *, NSInteger))completion {
	[self sendFunction:[[TDSearchGiftsForResale alloc] initWithGiftId:giftId order:[[TDGiftForResaleOrderPrice alloc] init] forCrafting:NO forStars:YES attributes:[NSArray array] offset:offset ?: @"" limit:(int32_t)(limit > 0 ? limit : 30)]
		typedCompletion:^(TDGiftsForResale *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion([NSArray array], @"", 0);
				return;
			}
			NSMutableArray *out = [NSMutableArray array];
			for (TDGiftForResale *forResale in result.gifts) {
				if (!forResale.gift)
					continue;
				NSMutableDictionary *row = TGPayBareGiftRow(forResale.gift, forResale.receivedGiftId);
				[row setObject:@(forResale.gift.resaleParameters.starCount) forKey:@"resaleStarCount"];
				[out addObject:row];
			}
			completion(out, result.nextOffset, result.totalCount);
		}];
}

- (void)setResalePrice:(long long)starCount
	   forReceivedGift:(NSString *)giftId
			completion:(void (^)(BOOL, NSString *))completion {
	TDGiftResalePrice *price = starCount > 0 ? [[TDGiftResalePriceStar alloc] initWithStarCount:starCount] : nil;
	[self tg_succeedsWithError:[[TDSetGiftResalePrice alloc] initWithReceivedGiftId:giftId ?: @"" price:price]
					completion:completion];
}

- (void)buyResoldGiftNamed:(NSString *)name
			  forStarCount:(long long)starCount
				completion:(void (^)(BOOL, long long, NSString *))completion {
	TDGiftResalePrice *price = [[TDGiftResalePriceStar alloc] initWithStarCount:starCount];
	[self sendFunction:[[TDSendResoldGift alloc] initWithGiftName:name ?: @"" ownerId:[self tg_ownSender] price:price text:nil isPrivate:NO]
		typedCompletion:^(TDGiftResaleResult *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(NO, 0, TGPayErrorText(error));
				return;
			}
			if ([result isKindOfClass:TDGiftResaleResultOk.class]) {
				completion(YES, 0, nil);
				return;
			}
			if ([result isKindOfClass:TDGiftResaleResultPriceIncreased.class]) {
				TDGiftResalePrice *newPrice = ((TDGiftResaleResultPriceIncreased *)result).price;
				long long newStarCount = [newPrice isKindOfClass:TDGiftResalePriceStar.class] ? ((TDGiftResalePriceStar *)newPrice).starCount : 0;
				completion(NO, newStarCount, nil);
				return;
			}
			completion(NO, 0, nil);
		}];
}

#pragma mark - gift collections

- (void)tg_collectionFunction:(TDFunction *)function completion:(void (^)(NSDictionary *collection))completion {
	[self sendFunction:function typedCompletion:^(TDGiftCollection *collection, TDError *error) {
		if (!completion)
			return;
		completion(error ? nil : TGPayCollectionRow(collection));
	}];
}

- (void)giftCollectionsWithCompletion:(void (^)(NSArray *))completion {
	[self sendFunction:[[TDGetGiftCollections alloc] initWithOwnerId:[self tg_ownSender]]
		typedCompletion:^(TDGiftCollections *result, TDError *error) {
			if (!completion)
				return;
			NSMutableArray *out = [NSMutableArray array];
			for (TDGiftCollection *collection in result.collections)
				[out addObject:TGPayCollectionRow(collection)];
			completion(out);
		}];
}

- (void)giftCollectionCountMaxWithCompletion:(void (^)(NSInteger))completion {
	static const NSInteger fallbackCountMax = 10;
	[self sendFunction:[[TDGetOption alloc] initWithName:@"gift_collection_count_max"]
		typedCompletion:^(TDOptionValue *value, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(fallbackCountMax);
				return;
			}
			long long count = [value isKindOfClass:TDOptionValueInteger.class] ? ((TDOptionValueInteger *)value).value : 0;
			completion(count > 0 ? (NSInteger)count : fallbackCountMax);
		}];
}

- (void)createGiftCollectionNamed:(NSString *)name
						  giftIds:(NSArray *)giftIds
					   completion:(void (^)(NSDictionary *))completion {
	[self tg_collectionFunction:[[TDCreateGiftCollection alloc] initWithOwnerId:[self tg_ownSender] name:name ?: @"" receivedGiftIds:giftIds ?: [NSArray array]]
					 completion:completion];
}

- (void)deleteGiftCollection:(int32_t)collectionId
				  completion:(void (^)(BOOL ok, NSString *error))completion {
	[self tg_succeedsWithError:[[TDDeleteGiftCollection alloc] initWithOwnerId:[self tg_ownSender] collectionId:collectionId]
					completion:completion];
}

- (void)renameGiftCollection:(int32_t)collectionId
						  to:(NSString *)name
				  completion:(void (^)(NSDictionary *))completion {
	[self tg_collectionFunction:[[TDSetGiftCollectionName alloc] initWithOwnerId:[self tg_ownSender] collectionId:collectionId name:name ?: @""]
					 completion:completion];
}

- (void)addGiftIds:(NSArray *)giftIds toCollection:(int32_t)collectionId
		completion:(void (^)(NSDictionary *))completion {
	[self tg_collectionFunction:[[TDAddGiftCollectionGifts alloc] initWithOwnerId:[self tg_ownSender] collectionId:collectionId receivedGiftIds:giftIds ?: [NSArray array]]
					 completion:completion];
}

- (void)removeGiftIds:(NSArray *)giftIds fromCollection:(int32_t)collectionId
		   completion:(void (^)(NSDictionary *))completion {
	[self tg_collectionFunction:[[TDRemoveGiftCollectionGifts alloc] initWithOwnerId:[self tg_ownSender] collectionId:collectionId receivedGiftIds:giftIds ?: [NSArray array]]
					 completion:completion];
}

- (void)reorderGiftCollections:(NSArray *)collectionIds
					completion:(void (^)(BOOL ok, NSString *error))completion {
	[self tg_succeedsWithError:[[TDReorderGiftCollections alloc] initWithOwnerId:[self tg_ownSender] collectionIds:collectionIds ?: [NSArray array]]
					completion:completion];
}

- (void)reorderGifts:(NSArray *)giftIds inCollection:(int32_t)collectionId
		  completion:(void (^)(NSDictionary *))completion {
	[self tg_collectionFunction:[[TDReorderGiftCollectionGifts alloc] initWithOwnerId:[self tg_ownSender] collectionId:collectionId receivedGiftIds:giftIds ?: [NSArray array]]
					 completion:completion];
}

#pragma mark - gift extras

- (void)canSendGiftWithId:(long long)giftId
			   completion:(void (^)(BOOL, NSString *))completion {
	[self sendFunction:[[TDCanSendGift alloc] initWithGiftId:giftId]
		typedCompletion:^(TDCanSendGiftResult *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(NO, nil);
				return;
			}
			if (result.kind == TDCanSendGiftResultKindCanSendGiftResultOk) {
				completion(YES, nil);
				return;
			}
			TDCanSendGiftResultFail *fail = [result isKindOfClass:TDCanSendGiftResultFail.class] ? (TDCanSendGiftResultFail *)result : nil;
			completion(NO, fail.reason.text ?: @"");
		}];
}

- (void)withdrawalUrlForUpgradedGift:(NSString *)giftId
							password:(NSString *)password
						  completion:(void (^)(NSString *, NSString *))completion {
	[self sendFunction:[[TDGetUpgradedGiftWithdrawalUrl alloc] initWithReceivedGiftId:giftId ?: @"" password:password ?: @""]
		typedCompletion:^(TDHttpUrl *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, TGPayErrorText(error) ?: TGStr_Stars_WithdrawLinkFailed());
				return;
			}
			NSString *url = result.url;
			completion(url.length ? url : nil, url.length ? nil : TGStr_Stars_WithdrawLinkFailed());
		}];
}

- (void)setProfileColoursFromGiftColoursId:(long long)coloursId
								completion:(void (^)(BOOL))completion {
	[self tg_succeeds:[[TDSetUpgradedGiftColors alloc] initWithUpgradedGiftColorsId:coloursId] completion:completion];
}

#pragma mark - paid messages

- (void)paidMessageRevenueFromUser:(int64_t)userId
						completion:(void (^)(long long))completion {
	[self sendFunction:[[TDGetPaidMessageRevenue alloc] initWithUserId:userId]
		typedCompletion:^(TDStarCount *result, TDError *error) {
			if (!completion)
				return;
			completion(error ? 0 : result.starCount);
		}];
}

- (void)allowUnpaidMessagesFromUser:(int64_t)userId
					 refundPayments:(BOOL)refund
						 completion:(void (^)(BOOL ok, NSString *error))completion {
	[self tg_succeedsWithError:[[TDAllowUnpaidMessagesFromUser alloc] initWithUserId:userId refundPayments:refund]
					completion:completion];
}

#pragma mark - paid reactions

static NSString *const TGPaidReactionAnonymousDefaultsKey = @"TGPaidReactionAnonymousDefault";
static BOOL TGPaidReactionAnonymousDefaultLoaded = NO;
static BOOL TGPaidReactionAnonymousDefault = NO;

- (BOOL)defaultPaidReactionIsAnonymous {
	if (!TGPaidReactionAnonymousDefaultLoaded) {
		TGPaidReactionAnonymousDefault =
			[[NSUserDefaults standardUserDefaults]
				boolForKey:[TGAccountManager defaultsKey:TGPaidReactionAnonymousDefaultsKey]];
		TGPaidReactionAnonymousDefaultLoaded = YES;
	}
	return TGPaidReactionAnonymousDefault;
}

- (void)setDefaultPaidReactionAnonymous:(BOOL)anonymous {
	TGPaidReactionAnonymousDefault = anonymous;
	TGPaidReactionAnonymousDefaultLoaded = YES;
	NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
	[defaults setBool:anonymous forKey:[TGAccountManager defaultsKey:TGPaidReactionAnonymousDefaultsKey]];
	[defaults synchronize];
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
		default:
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

- (void)cancelPaidReactionsOnMessage:(int64_t)messageId inChat:(int64_t)chatId {
	[self sendFunction:[[TDRemovePendingPaidMessageReactions alloc] initWithChatId:chatId messageId:messageId] typedCompletion:nil];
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
						@"name" : [self nameForUserId:userId] ?: @"",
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
