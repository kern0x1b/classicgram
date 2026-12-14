#import "TDLib.h"
#import "TGContactsService.h"
#import "TGStarsService.h"
#import "TGStrings.h"
#import "TGPremiumService.h"
#import "TGPremiumDerivation.h"
#import "TGStickerCatalogService.h"
#import "TGUserStatusDerivation.h"

static const int64_t TGPremiumGiftCodeSenderUserId = 777000;
static const int32_t TGPremiumGiftCodeHistoryLimit = 100;
static const int32_t TGPremiumGiveawayHistoryLimit = 40;

static const int32_t TGPremiumServiceFailureCode = 500;

static TDError *TGPremiumServiceFailure(NSString *message) {
	return [[TDError alloc] initWithCode:TGPremiumServiceFailureCode message:message];
}

static NSArray<NSString *> *TGPremiumDisplayLimitTags(void) {
	static NSArray<NSString *> *tags = nil;
	if (!tags)
		tags = @[
			@"pinnedChatCount", @"chatFolderCount",
			@"chatFolderChosenChatCount", @"pinnedArchivedChatCount",
			@"supergroupCount", @"createdPublicChatCount",
			@"savedAnimationCount", @"favoriteStickerCount",
			@"messageTextLength", @"captionLength", @"bioLength",
		];
	return tags;
}

@implementation TGPremiumService

+ (void)giftCodeMessagesWithCompletion:(void (^)(NSArray<TDMessage *> *_Nullable messages, TDError *_Nullable error))completion {
	[TGContactsService privateChatWithUserId:TGPremiumGiftCodeSenderUserId completion:^(TDChat *chat, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		[self chatHistoryWithChatId:chat.identifier fromMessageId:0 offset:0 limit:TGPremiumGiftCodeHistoryLimit onlyLocal:NO completion:^(TDMessages *history, TDError *historyError) {
			if (historyError != nil) {
				completion(nil, historyError);
				return;
			}
			NSMutableArray<TDMessage *> *messages = [NSMutableArray array];
			for (TDMessage *message in history.messages) {
				if ([message.content isKindOfClass:TDMessagePremiumGiftCode.class] || [message.content isKindOfClass:TDMessageGiveawayPrizeStars.class])
					[messages addObject:message];
			}
			completion(messages, nil);
		}];
	}];
}

+ (void)premiumUploadLimitAndStarCountWithCompletion:(void (^)(TDOptionValueInteger *_Nullable maxUploadFileSize, TDOptionValueInteger *_Nullable starCount, TDError *_Nullable error))completion {
	[self optionWithName:@"premium_max_upload_file_size" completion:^(TDOptionValue *uploadOption, TDError *uploadError) {
		if (uploadError != nil) {
			completion(nil, nil, uploadError);
			return;
		}
		if (![uploadOption isKindOfClass:TDOptionValueInteger.class]) {
			completion(nil, nil, TGPremiumServiceFailure(@"PREMIUM_UPLOAD_LIMIT_UNAVAILABLE"));
			return;
		}
		[self optionWithName:@"owned_star_count" completion:^(TDOptionValue *starOption, TDError *starError) {
			if (starError != nil) {
				completion(nil, nil, starError);
				return;
			}
			if (![starOption isKindOfClass:TDOptionValueInteger.class]) {
				completion(nil, nil, TGPremiumServiceFailure(@"OWNED_STAR_COUNT_UNAVAILABLE"));
				return;
			}
			completion((TDOptionValueInteger *)uploadOption, (TDOptionValueInteger *)starOption, nil);
		}];
	}];
}

+ (void)premiumLimitsWithCompletion:(void (^)(NSArray<TDPremiumLimit *> *_Nullable limits, TDError *_Nullable error))completion {
	NSMutableArray<TDPremiumLimitType *> *limitTypes = [NSMutableArray array];
	for (NSString *tag in TGPremiumDisplayLimitTags()) {
		NSString *fullType = TGPremiumFullType(tag, @"premiumLimitType");
		if (!fullType) {
			completion(nil, TGPremiumServiceFailure(@"PREMIUM_LIMIT_TYPE_UNKNOWN"));
			return;
		}
		[limitTypes addObject:[TDPremiumLimitType objectWithTypeName:fullType]];
	}
	NSMutableArray *results = [NSMutableArray arrayWithCapacity:limitTypes.count];
	for (NSUInteger index = 0; index < limitTypes.count; index++)
		[results addObject:[NSNull null]];
	__block NSUInteger pending = limitTypes.count;
	__block TDError *firstError = nil;
	[limitTypes enumerateObjectsUsingBlock:^(TDPremiumLimitType *limitType, NSUInteger index, BOOL *stop) {
		[self premiumLimitWithLimitType:limitType completion:^(TDPremiumLimit *limit, TDError *error) {
			if (error != nil && firstError == nil)
				firstError = error;
			if (limit != nil)
				results[index] = limit;
			pending--;
			if (pending != 0)
				return;
			if (firstError != nil) {
				completion(nil, firstError);
				return;
			}
			NSMutableArray<TDPremiumLimit *> *limits = [NSMutableArray array];
			for (id result in results) {
				if (![result isKindOfClass:TDPremiumLimit.class]) {
					completion(nil, TGPremiumServiceFailure(@"PREMIUM_LIMIT_UNAVAILABLE"));
					return;
				}
				[limits addObject:result];
			}
			completion(limits, nil);
		}];
	}];
}

+ (void)premiumFeaturesWithCompletion:(void (^)(NSArray<TDPremiumFeature *> *_Nullable features, TDError *_Nullable error))completion {
	[self premiumFeaturesWithSource:[[TDPremiumSourceSettings alloc] init] completion:^(TDPremiumFeatures *result, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		NSMutableArray<TDPremiumFeature *> *features = [NSMutableArray array];
		for (TDPremiumFeature *feature in result.features) {
			if (feature.kind != TDPremiumFeatureKindUnknown)
				[features addObject:feature];
		}
		completion(features, nil);
	}];
}

+ (void)businessFeaturesWithCompletion:(void (^)(NSArray<TDBusinessFeature *> *_Nullable features, TDError *_Nullable error))completion {
	[self businessFeaturesWithSource:nil completion:^(TDBusinessFeatures *result, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		NSMutableArray<TDBusinessFeature *> *features = [NSMutableArray array];
		for (TDBusinessFeature *feature in result.features) {
			if (feature.kind != TDBusinessFeatureKindUnknown)
				[features addObject:feature];
		}
		completion(features, nil);
	}];
}

+ (void)launchPrepaidGiveawayWithId:(long long)giveawayId inChat:(int64_t)chatId winnerCount:(NSInteger)winnerCount winnersDate:(NSTimeInterval)winnersDate onlyNewMembers:(BOOL)onlyNewMembers hasPublicWinners:(BOOL)hasPublicWinners countryCodes:(NSArray<NSString *> *)countryCodes prizeDescription:(NSString *)prizeDescription stars:(long long)stars completion:(void (^)(TDError *_Nullable error))completion {
	TDGiveawayParameters *parameters = [[TDGiveawayParameters alloc] initWithBoostedChatId:chatId
																		 additionalChatIds:@[]
																	  winnersSelectionDate:(int32_t)winnersDate
																			onlyNewMembers:onlyNewMembers
																		  hasPublicWinners:hasPublicWinners
																			  countryCodes:countryCodes
																		  prizeDescription:prizeDescription];
	[self launchPrepaidGiveawayWithGiveawayId:giveawayId parameters:parameters winnerCount:(int32_t)winnerCount starCount:stars completion:^(__unused TDOk *result, TDError *error) {
		completion(error);
	}];
}

+ (void)enteredGiveawaysWithLimit:(NSInteger)limit completion:(void (^)(NSArray<TDMessage *> *_Nullable messages, NSArray<TDGiveawayInfo *> *_Nullable infos, TDError *_Nullable error))completion {
	[self availableBoostSlotsWithCompletion:^(TDChatBoostSlots *slots, TDError *error) {
		if (error != nil) {
			completion(nil, nil, error);
			return;
		}
		NSMutableArray<NSNumber *> *chatIds = [NSMutableArray array];
		for (TDChatBoostSlot *slot in slots.slots) {
			NSNumber *chatId = @(slot.currentlyBoostedChatId);
			if (slot.currentlyBoostedChatId && ![chatIds containsObject:chatId])
				[chatIds addObject:chatId];
		}
		[self giveawayMessagesFromChats:chatIds index:0 results:[NSMutableArray array] limit:limit completion:^(NSMutableArray<TDMessage *> *messages, TDError *messagesError) {
			if (messagesError != nil) {
				completion(nil, nil, messagesError);
				return;
			}
			[messages sortUsingComparator:^NSComparisonResult(TDMessage *left, TDMessage *right) {
				if (left.date == right.date)
					return NSOrderedSame;
				return left.date > right.date ? NSOrderedAscending : NSOrderedDescending;
			}];
			[self giveawayInfosForMessages:messages index:0 infos:[NSMutableArray array] completion:^(NSMutableArray<TDGiveawayInfo *> *infos, TDError *infoError) {
				if (infoError != nil) {
					completion(nil, nil, infoError);
					return;
				}
				completion(messages, infos, nil);
			}];
		}];
	}];
}

+ (void)giveawayMessagesFromChats:(NSArray<NSNumber *> *)chatIds index:(NSUInteger)index results:(NSMutableArray<TDMessage *> *)results limit:(NSInteger)limit completion:(void (^)(NSMutableArray<TDMessage *> *_Nullable, TDError *_Nullable))completion {
	if (index >= chatIds.count || (NSInteger)results.count >= limit) {
		completion(results, nil);
		return;
	}
	[self chatHistoryWithChatId:chatIds[index].longLongValue fromMessageId:0 offset:0 limit:TGPremiumGiveawayHistoryLimit onlyLocal:NO completion:^(TDMessages *history, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		for (TDMessage *message in history.messages) {
			if ([message.content isKindOfClass:TDMessageGiveaway.class] && (NSInteger)results.count < limit)
				[results addObject:message];
		}
		[self giveawayMessagesFromChats:chatIds index:index + 1 results:results limit:limit completion:completion];
	}];
}

+ (void)giveawayInfosForMessages:(NSArray<TDMessage *> *)messages index:(NSUInteger)index infos:(NSMutableArray<TDGiveawayInfo *> *)infos completion:(void (^)(NSMutableArray<TDGiveawayInfo *> *_Nullable, TDError *_Nullable))completion {
	if (index >= messages.count) {
		completion(infos, nil);
		return;
	}
	TDMessage *message = messages[index];
	[self giveawayInfoWithChatId:message.chatId messageId:message.identifier completion:^(TDGiveawayInfo *info, TDError *error) {
		if (error != nil) {
			completion(nil, error);
			return;
		}
		[infos addObject:info];
		[self giveawayInfosForMessages:messages index:index + 1 infos:infos completion:completion];
	}];
}

+ (void)giftPremiumToUserWithId:(int64_t)userId months:(NSInteger)months stars:(int64_t)stars message:(NSString *)message completion:(void (^)(TDError *_Nullable error))completion {
	TDFormattedText *text = [[TDFormattedText alloc] initWithText:message entities:[NSArray array]];
	TDTelegramPaymentPurposePremiumGift *purpose = [[TDTelegramPaymentPurposePremiumGift alloc] initWithCurrency:@"XTR" amount:stars userId:userId monthCount:(int32_t)months text:text];
	TDInputInvoice *invoice = [[TDInputInvoiceTelegram alloc] initWithPurpose:purpose];
	[TGStarsService paymentFormWithInputInvoice:invoice theme:nil completion:^(TDPaymentForm *form, TDError *formError) {
		if (formError != nil) {
			completion(formError);
			return;
		}
		[TGStarsService sendPaymentFormWithInputInvoice:invoice paymentFormId:form.identifier orderInfoId:@"" shippingOptionId:@"" credentials:nil tipAmount:0 completion:^(TDPaymentResult *result, TDError *payError) {
			if (payError != nil) {
				completion(payError);
				return;
			}
			if (!result.success && !result.verificationUrl.length) {
				completion(TGPremiumServiceFailure(TGStr_Login_UnknownError()));
				return;
			}
			completion(nil);
		}];
	}];
}

+ (void)pickableEmojiStatusStickersWithCompletion:(void (^)(NSArray<TDSticker *> *_Nullable, TDError *_Nullable))completion {
	[self themedEmojiStatusesWithCompletion:^(TDEmojiStatusCustomEmojis *themed, TDError *themedError) {
		if (themedError != nil) {
			completion(nil, themedError);
			return;
		}
		[self recentEmojiStatusesWithCompletion:^(TDEmojiStatuses *recent, TDError *recentError) {
			if (recentError != nil) {
				completion(nil, recentError);
				return;
			}
			[self defaultEmojiStatusesWithCompletion:^(TDEmojiStatusCustomEmojis *defaults, TDError *defaultError) {
				if (defaultError != nil) {
					completion(nil, defaultError);
					return;
				}
				NSArray<NSNumber *> *ids = TGUserStatusMergePickableEmojiIds(themed.customEmojiIds,
					TGEmojiStatusesCustomEmojiIds(recent), defaults.customEmojiIds, 40);
				[TGStickerCatalogService stickersForCustomEmojiIds:ids completion:completion];
			}];
		}];
	}];
}

+ (void)pickableChatEmojiStatusStickersForChat:(int64_t)chatId completion:(void (^)(NSArray<TDSticker *> *_Nullable, TDError *_Nullable))completion {
	[self themedChatEmojiStatusesWithCompletion:^(TDEmojiStatusCustomEmojis *themed, TDError *themedError) {
		if (themedError != nil) {
			completion(nil, themedError);
			return;
		}
		[self defaultChatEmojiStatusesWithCompletion:^(TDEmojiStatusCustomEmojis *defaults, TDError *defaultError) {
			if (defaultError != nil) {
				completion(nil, defaultError);
				return;
			}
			[self disallowedChatEmojiStatusesWithCompletion:^(TDEmojiStatusCustomEmojis *disallowed, TDError *disallowedError) {
				if (disallowedError != nil) {
					completion(nil, disallowedError);
					return;
				}
				NSSet<NSNumber *> *disallowedIds = [NSSet setWithArray:disallowed.customEmojiIds];
				NSMutableArray<NSNumber *> *ids = [NSMutableArray array];
				for (NSNumber *customEmojiId in TGUserStatusMergePickableEmojiIds(themed.customEmojiIds, @[], defaults.customEmojiIds, 40)) {
					if (![disallowedIds containsObject:customEmojiId])
						[ids addObject:customEmojiId];
				}
				[TGStickerCatalogService stickersForCustomEmojiIds:ids completion:completion];
			}];
		}];
	}];
}

+ (void)setMyEmojiStatusCustomEmojiId:(int64_t)customEmojiId expirationDate:(int32_t)expirationDate completion:(void (^)(TDError *_Nullable))completion {
	[self setEmojiStatusWithEmojiStatus:TGEmojiStatusForCustomEmoji(customEmojiId, expirationDate) completion:^(TDOk *ok, TDError *error) {
		completion(error);
	}];
}

+ (void)setChatEmojiStatusCustomEmojiId:(int64_t)customEmojiId expirationDate:(int32_t)expirationDate forChat:(int64_t)chatId completion:(void (^)(TDError *_Nullable))completion {
	[self setChatEmojiStatusWithChatId:chatId emojiStatus:TGEmojiStatusForCustomEmoji(customEmojiId, expirationDate) completion:^(TDOk *ok, TDError *error) {
		completion(error);
	}];
}

@end
