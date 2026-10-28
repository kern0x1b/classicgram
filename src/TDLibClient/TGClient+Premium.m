#import "TGClient+Premium.h"
#import "TGDateUtils.h"
#import "TGClient+Private.h"
#import "TGClient+TypedAnswer.h"
#import "TGClient+Notifications.h"
#import "TGClient+Payments.h"
#import "TGPremiumDerivation.h"
#import "TGFlattenPremium.h"
#import "TGFlattenPayments.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDError.h"
#import "TDOk.h"
#import "TDGetOption.h"
#import "TDOptionValue.h"
#import "TDGetPremiumState.h"
#import "TDPremiumState.h"
#import "TDGetPremiumLimit.h"
#import "TDPremiumLimit.h"
#import "TDPremiumLimitType.h"
#import "TDGetPremiumFeatures.h"
#import "TDPremiumFeatures.h"
#import "TDPremiumFeature.h"
#import "TDPremiumSourceSettings.h"
#import "TDGetBusinessFeatures.h"
#import "TDBusinessFeatures.h"
#import "TDViewPremiumFeature.h"
#import "TDGetPremiumInfoSticker.h"
#import "TDSticker.h"
#import "TDCheckPremiumGiftCode.h"
#import "TDPremiumGiftCodeInfo.h"
#import "TDApplyPremiumGiftCode.h"
#import "TDGetPremiumGiftPaymentOptions.h"
#import "TDPremiumGiftPaymentOptions.h"
#import "TDGetGiveawayInfo.h"
#import "TDGiveawayInfo.h"
#import "TDGiveawayInfoOngoing.h"
#import "TDGiveawayPrize.h"
#import "TDLaunchPrepaidGiveaway.h"
#import "TDGiveawayParameters.h"
#import "TDGetChatBoostStatus.h"
#import "TDChatBoostStatus.h"
#import "TDGetChatBoostLink.h"
#import "TDChatBoostLink.h"
#import "TDCreatePrivateChat.h"
#import "TDChat.h"
#import "TDGetChatHistory.h"
#import "TDMessages.h"
#import "TDGetAvailableChatBoostSlots.h"
#import "TDChatBoostSlots.h"
#import "TDGetChatBoosts.h"
#import "TDFoundChatBoosts.h"
#import "TDGetChatBoostFeatures.h"
#import "TDChatBoostFeatures.h"
#import "TDGetConnectedAffiliatePrograms.h"
#import "TDConnectedAffiliatePrograms.h"
#import "TDSearchAffiliatePrograms.h"
#import "TDFoundAffiliatePrograms.h"
#import "TDAffiliateTypeCurrentUser.h"
#import "TDAffiliateProgramSortOrderProfitability.h"
#import "TDConnectAffiliateProgram.h"
#import "TDConnectedAffiliateProgram.h"
#import "TDDisconnectAffiliateProgram.h"
#import "TDGetStarTransactions.h"
#import "TDStarTransactions.h"
#import "TDMessageSender.h"
#import "TDMessageSenderUser.h"
#import "TDRecognizeSpeech.h"

static const int32_t TGPremiumFailureCode = 500;

static TDError *TGPremiumFailure(NSString *message) {
	return [[TDError alloc] initWithCode:TGPremiumFailureCode message:message];
}

static NSString *TGPremiumShortDate(NSTimeInterval seconds) {
	if (seconds <= 0)
		return @"";
	return [TGDateUtils stringForFullDate:(int)seconds];
}

NSString *const TGSpeechRecognitionTrialDidChangeNotification = @"TGSpeechRecognitionTrialDidChangeNotification";

static NSArray *TGPremiumArray(id value) {
	return [value isKindOfClass:[NSArray class]] ? value : [NSArray array];
}

static NSDictionary *TGPremiumDict(id value) {
	return [value isKindOfClass:[NSDictionary class]] ? value : nil;
}

static NSString *TGPremiumString(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

static NSNumber *TGPremiumNumber(id value) {
	return [value isKindOfClass:[NSNumber class]] ? value : [NSNumber numberWithInt:0];
}

static NSNumber *TGPremiumInt64(id value) {
	if ([value isKindOfClass:[NSNumber class]])
		return value;
	if ([value isKindOfClass:[NSString class]])
		return [NSNumber numberWithLongLong:[value longLongValue]];
	return [NSNumber numberWithInt:0];
}

static NSArray *TGPremiumDisplayLimitTypes(void) {
	static NSArray *types = nil;
	if (!types)
		types = [[NSArray alloc] initWithObjects:
					@"pinnedChatCount", @"chatFolderCount",
				@"chatFolderChosenChatCount", @"pinnedArchivedChatCount",
				@"supergroupCount", @"createdPublicChatCount",
				@"savedAnimationCount", @"favoriteStickerCount",
				@"messageTextLength", @"captionLength", @"bioLength", nil];
	return types;
}

@implementation TGClient (Premium)

#pragma mark - account state

- (BOOL)isPremiumAccount {
	NSDictionary *me = self.me;
	return [me isKindOfClass:[NSDictionary class]] &&
		[me[@"is_premium"] boolValue];
}

+ (BOOL)isPremiumUser:(NSDictionary *)user {
	return [user isKindOfClass:[NSDictionary class]] &&
		[user[@"is_premium"] boolValue];
}

- (void)premiumOptionNamed:(NSString *)name completion:(void (^)(NSNumber *, TDError *))completion {
	[self sendFunction:[[TDGetOption alloc] initWithName:name] typedCompletion:^(TDOptionValue *option, TDError *error) {
		if (!completion)
			return;
		if (error != nil) {
			completion(nil, error);
			return;
		}
		id value = option.rawJSON[@"value"];
		if ([value isKindOfClass:[NSNumber class]]) {
			completion(value, nil);
			return;
		}
		if ([value isKindOfClass:[NSString class]]) {
			completion([NSNumber numberWithLongLong:[value longLongValue]], nil);
			return;
		}
		completion(nil, nil);
	}];
}

- (void)premiumSubscriptionWithCompletion:(void (^)(NSDictionary *, TDError *))completion {
	BOOL active = [self isPremiumAccount];
	[self sendFunction:[[TDGetPremiumState alloc] init] typedCompletion:^(TDPremiumState *result, TDError *error) {
		if (!completion)
			return;
		if (error != nil) {
			completion(nil, error);
			return;
		}
		NSDictionary *state = result.rawJSON;
		NSMutableDictionary *out = [NSMutableDictionary dictionary];
		[out setObject:[NSNumber numberWithBool:active] forKey:@"active"];

		NSDictionary *text = TGPremiumDict(state[@"state"]);
		[out setObject:TGPremiumString(text[@"text"]) forKey:@"text"];

		[out setObject:(active ? TGStr_Stars_Subscription_Active() : @"") forKey:@"expiresText"];

		NSMutableArray *options = [NSMutableArray array];
		NSArray *raw = TGPremiumArray(state[@"payment_options"]);
		for (id entry in raw) {
			NSDictionary *wrapper = TGPremiumDict(entry);
			if (!wrapper)
				continue;
			NSDictionary *option = TGPremiumDict(wrapper[@"payment_option"]);
			if (!option)
				continue;
			[options addObject:@{
				@"currency" : TGPremiumString(option[@"currency"]),
				@"amount" : TGPremiumNumber(option[@"amount"]),
				@"months" : TGPremiumNumber(option[@"month_count"]),
				@"discount" : TGPremiumNumber(option[@"discount_percentage"]),
				@"current" : [NSNumber numberWithBool:[wrapper[@"is_current"] boolValue]],
				@"upgrade" : [NSNumber numberWithBool:[wrapper[@"is_upgrade"] boolValue]],
				@"storeProductId" : TGPremiumString(option[@"store_product_id"])
			}];
		}
		[out setObject:options forKey:@"options"];
		completion(out, nil);
	}];
}

- (void)premiumOptionsWithCompletion:(void (^)(NSDictionary *, TDError *))completion {
	NSArray *names = [NSArray arrayWithObjects:
			@"is_premium", @"is_premium_available",
		@"premium_upload_speedup", @"premium_download_speedup",
		@"premium_max_upload_file_size", @"owned_star_count", nil];
	NSArray *keys = [NSArray arrayWithObjects:
			@"isPremium", @"isPremiumAvailable",
		@"uploadSpeedup", @"downloadSpeedup",
		@"maxUploadFileSize", @"starCount", nil];
	NSMutableDictionary *out = [NSMutableDictionary dictionary];
	__block NSUInteger pending = names.count;
	__block TDError *firstError = nil;
	NSInteger i = 0;
	for (i = 0; i < names.count; i++) {
		NSString *key = [keys objectAtIndex:i];
		[self premiumOptionNamed:[names objectAtIndex:i] completion:^(NSNumber *value, TDError *error) {
			if (error != nil && firstError == nil)
				firstError = error;
			[out setObject:(value ? value : [NSNumber numberWithInt:0]) forKey:key];
			pending--;
			if (pending == 0) {
				if (!completion)
					return;
				if (firstError != nil) {
					completion(nil, firstError);
					return;
				}
				if (![out objectForKey:@"maxUploadFileSize"] ||
					![[out objectForKey:@"maxUploadFileSize"] longLongValue])
					[out setObject:[NSNumber numberWithLongLong:2000LL * 1024 * 1024]
							forKey:@"maxUploadFileSize"];
				completion(out, nil);
			}
		}];
	}
}

#pragma mark - limits

- (void)premiumLimit:(NSString *)limitType
		  completion:(void (^)(NSDictionary *, TDError *))completion {
	NSString *type = TGPremiumFullType(limitType, @"premiumLimitType");
	if (!type) {
		if (completion)
			completion(nil, TGPremiumFailure(TGStr_Login_UnknownError()));
		return;
	}
	TDPremiumLimitType *limitTypeObject = [TDPremiumLimitType objectWithJSON:@{@"@type" : type}];
	[self sendFunction:[[TDGetPremiumLimit alloc] initWithLimitType:limitTypeObject] typedCompletion:^(TDPremiumLimit *result, TDError *error) {
		if (!completion)
			return;
		if (error != nil) {
			completion(nil, error);
			return;
		}
		NSDictionary *limit = result.rawJSON;
		NSString *tag = TGPremiumTag(TGPremiumDict(limit[@"type"]), @"premiumLimitType");
		if (!tag.length)
			tag = limitType;
		completion(@{
			@"type" : tag,
			@"title" : TGPremiumLimitTitle(tag),
			@"default" : TGPremiumNumber(limit[@"default_value"]),
			@"premium" : TGPremiumNumber(limit[@"premium_value"])
		}, nil);
	}];
}

- (void)premiumLimitsWithCompletion:(void (^)(NSArray *, TDError *))completion {
	NSArray *types = TGPremiumDisplayLimitTypes();
	NSMutableDictionary *byType = [NSMutableDictionary dictionary];
	__block NSUInteger pending = types.count;
	__block TDError *firstError = nil;
	for (NSString *type in types) {
		[self premiumLimit:type completion:^(NSDictionary *limit, TDError *error) {
			if (error != nil && firstError == nil)
				firstError = error;
			if (limit)
				[byType setObject:limit forKey:type];
			pending--;
			if (pending == 0) {
				if (!completion)
					return;
				if (firstError != nil) {
					completion(nil, firstError);
					return;
				}
				NSMutableArray *out = [NSMutableArray array];
				for (NSString *ordered in types) {
					NSDictionary *ordered_limit = [byType objectForKey:ordered];
					if (ordered_limit)
						[out addObject:ordered_limit];
				}
				completion(out, nil);
			}
		}];
	}
}

- (void)effectivePremiumLimit:(NSString *)limitType
				   completion:(void (^)(NSInteger, TDError *))completion {
	BOOL premium = [self isPremiumAccount];
	[self premiumLimit:limitType completion:^(NSDictionary *limit, TDError *error) {
		if (!completion)
			return;
		if (error != nil) {
			completion(0, error);
			return;
		}
		completion([limit[premium ? @"premium" : @"default"] integerValue], nil);
	}];
}

#pragma mark - feature catalogue

- (void)premiumFeaturesWithCompletion:(void (^)(NSArray *, TDError *))completion {
	TDPremiumSourceSettings *source = [[TDPremiumSourceSettings alloc] init];
	[self sendFunction:[[TDGetPremiumFeatures alloc] initWithSource:source] typedCompletion:^(TDPremiumFeatures *result, TDError *error) {
		if (!completion)
			return;
		if (error != nil) {
			completion(nil, error);
			return;
		}
		NSMutableArray *out = [NSMutableArray array];
		for (id entry in TGPremiumArray(result.rawJSON[@"features"])) {
			NSString *tag = TGPremiumTag(TGPremiumDict(entry), @"premiumFeature");
			if (!tag.length)
				continue;
			[out addObject:@{
				@"type" : tag,
				@"title" : TGPremiumFeatureTitle(tag),
				@"subtitle" : TGPremiumFeatureSubtitle(tag),
				@"supported" : [NSNumber numberWithBool:TGPremiumFeatureSupported(tag)]
			}];
		}
		completion(out, nil);
	}];
}

- (void)businessFeaturesWithCompletion:(void (^)(NSArray *, TDError *))completion {
	[self sendFunction:[[TDGetBusinessFeatures alloc] initWithSource:nil] typedCompletion:^(TDBusinessFeatures *result, TDError *error) {
		if (!completion)
			return;
		if (error != nil) {
			completion(nil, error);
			return;
		}
		NSMutableArray *out = [NSMutableArray array];
		for (id entry in TGPremiumArray(result.rawJSON[@"features"])) {
			NSString *tag = TGPremiumTag(TGPremiumDict(entry), @"businessFeature");
			if (!tag.length)
				continue;
			[out addObject:@{
				@"type" : tag,
				@"title" : TGPremiumBusinessTitle(tag),
				@"subtitle" : TGPremiumBusinessSubtitle(tag),
				@"supported" : [NSNumber numberWithBool:NO]
			}];
		}
		completion(out, nil);
	}];
}

- (void)viewPremiumFeature:(NSString *)featureType {
	NSString *type = TGPremiumFullType(featureType, @"premiumFeature");
	if (!type)
		return;
	TDPremiumFeature *feature = [TDPremiumFeature objectWithJSON:@{@"@type" : type}];
	[self sendFunction:[[TDViewPremiumFeature alloc] initWithFeature:feature] typedCompletion:nil];
}

- (void)premiumInfoStickerForMonths:(NSInteger)monthCount
						 completion:(void (^)(NSDictionary *, TDError *))completion {
	[self sendFunction:[[TDGetPremiumInfoSticker alloc] initWithMonthCount:(int32_t)monthCount] typedCompletion:^(TDSticker *result, TDError *error) {
		if (!completion)
			return;
		if (error != nil) {
			completion(nil, error);
			return;
		}
		NSDictionary *sticker = result.rawJSON;
		NSDictionary *file = TGPremiumDict(sticker[@"sticker"]);
		NSDictionary *thumb = TGPremiumDict(sticker[@"thumbnail"]);
		NSDictionary *thumbFile = TGPremiumDict(thumb[@"file"]);
		completion(@{
			@"fileId" : TGPremiumNumber(file[@"id"]),
			@"thumbnailFileId" : TGPremiumNumber(thumbFile[@"id"]),
			@"emoji" : TGPremiumString(sticker[@"emoji"]),
			@"width" : TGPremiumNumber(sticker[@"width"]),
			@"height" : TGPremiumNumber(sticker[@"height"])
		}, nil);
	}];
}

#pragma mark - gift codes

- (void)checkGiftCode:(NSString *)code
		   completion:(void (^)(NSDictionary *, TDError *))completion {
	if (![code isKindOfClass:[NSString class]] || !code.length) {
		if (completion)
			completion(nil, TGPremiumFailure(TGStr_PrivacySettings_PleaseEnterTheCode()));
		return;
	}
	[self sendFunction:[[TDCheckPremiumGiftCode alloc] initWithCode:code] typedCompletion:^(TDPremiumGiftCodeInfo *result, TDError *error) {
		if (!completion)
			return;
		if (error != nil) {
			completion(nil, error);
			return;
		}
		NSDictionary *info = result.rawJSON;
		NSDictionary *creator = TGPremiumDict(info[@"creator_id"]);
		BOOL creatorIsChat = TDMessageSenderKindForTypeName(TGPremiumString(creator[@"@type"])) == TDMessageSenderKindMessageSenderChat;
		NSNumber *creatorId = creatorIsChat ? TGPremiumNumber(creator[@"chat_id"])
											: TGPremiumNumber(creator[@"user_id"]);
		long long useDate = [TGPremiumNumber(info[@"use_date"]) longLongValue];
		completion(@{
			@"code" : code,
			@"creatorId" : creatorId,
			@"creatorIsChat" : [NSNumber numberWithBool:creatorIsChat],
			@"creationDate" : TGPremiumNumber(info[@"creation_date"]),
			@"fromGiveaway" : [NSNumber numberWithBool:[info[@"is_from_giveaway"] boolValue]],
			@"giveawayMessageId" : TGPremiumNumber(info[@"giveaway_message_id"]),
			@"months" : TGPremiumNumber(info[@"month_count"]),
			@"days" : TGPremiumNumber(info[@"day_count"]),
			@"userId" : TGPremiumNumber(info[@"user_id"]),
			@"useDate" : TGPremiumNumber(info[@"use_date"]),
			@"used" : [NSNumber numberWithBool:useDate > 0]
		}, nil);
	}];
}

- (void)applyGiftCode:(NSString *)code
		   completion:(void (^)(TDError *))completion {
	if (![code isKindOfClass:[NSString class]] || !code.length) {
		if (completion)
			completion(TGPremiumFailure(TGStr_PrivacySettings_PleaseEnterTheCode()));
		return;
	}
	[self sendFunction:[[TDApplyPremiumGiftCode alloc] initWithCode:code] typedCompletion:^(__unused TDOk *ok, TDError *error) {
		if (completion)
			completion(error);
	}];
}

#pragma mark - gifting premium

- (void)premiumGiftPaymentOptionsWithCompletion:(void (^)(NSArray *, TDError *))completion {
	[self sendFunction:[[TDGetPremiumGiftPaymentOptions alloc] init] typedCompletion:^(TDPremiumGiftPaymentOptions *result, TDError *error) {
		if (!completion)
			return;
		if (error != nil) {
			completion(nil, error);
			return;
		}
		NSMutableArray *out = [NSMutableArray array];
		for (id entry in TGPremiumArray(result.rawJSON[@"options"])) {
			NSDictionary *option = TGPremiumDict(entry);
			if (!option)
				continue;
			long long stars = [TGPremiumNumber(option[@"star_count"]) longLongValue];
			if (stars <= 0)
				continue;
			[out addObject:@{
				@"months" : TGPremiumNumber(option[@"month_count"]),
				@"stars" : [NSNumber numberWithLongLong:stars],
				@"discount" : TGPremiumNumber(option[@"discount_percentage"]),
			}];
		}
		completion(out, nil);
	}];
}

- (void)giftPremiumToUser:(int64_t)userId
				   months:(NSInteger)months
					stars:(long long)stars
				  message:(NSString *)message
			   completion:(void (^)(TDError *))completion {
	NSString *text = [message isKindOfClass:[NSString class]] ? message : @"";
	__weak typeof(self) weakSelf = self;
	[self paymentFormForPremiumGiftToUser:userId
								 currency:@"XTR"
								   amount:stars
							   monthCount:months
									 text:text
							   completion:^(NSDictionary *form, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			if (completion)
				completion(error);
			return;
		}
		[strongSelf payStarsPaymentForm:form completion:^(TDError *payError) {
			if (completion)
				completion(payError);
		}];
	}];
}

#pragma mark - giveaways

- (void)giveawayInfoForMessage:(int64_t)messageId
						inChat:(int64_t)chatId
					completion:(void (^)(NSDictionary *, TDError *))completion {
	[self sendFunction:[[TDGetGiveawayInfo alloc] initWithChatId:chatId messageId:messageId] typedCompletion:^(TDGiveawayInfo *result, TDError *error) {
		if (!completion)
			return;
		if (error != nil) {
			completion(nil, error);
			return;
		}
		NSDictionary *info = result.rawJSON;
		BOOL ongoing = TDGiveawayInfoKindForTypeName(TGPremiumString(info[@"@type"])) == TDGiveawayInfoKindGiveawayInfoOngoing;
		NSMutableDictionary *out = [NSMutableDictionary dictionary];
		[out setObject:[NSNumber numberWithBool:ongoing] forKey:@"ongoing"];
		[out setObject:TGPremiumNumber(info[@"creation_date"]) forKey:@"creationDate"];

		if (ongoing) {
			NSDictionary *status = TGPremiumDict(info[@"status"]);
			NSString *tag = TGPremiumTag(status, @"giveawayParticipantStatus");
			BOOL ended = [info[@"is_ended"] boolValue];
			NSString *channelTitle = [self titleForChatId:chatId];
			NSString *statusText;
			if ([tag isEqualToString:@"alreadyWasMember"]) {
				NSString *joinedDate = TGPremiumShortDate(
					[TGPremiumNumber(status[@"joined_chat_date"]) doubleValue]);
				statusText = TGStr_Chat_Giveaway_Info_NotAllowedJoinedEarly(joinedDate);
			} else if ([tag isEqualToString:@"administrator"]) {
				long long adminChatId = [TGPremiumNumber(status[@"chat_id"]) longLongValue];
				NSString *adminChatTitle = adminChatId ? [self titleForChatId:adminChatId] : channelTitle;
				statusText = TGStr_Chat_Giveaway_Info_NotAllowedAdmin(adminChatTitle ?: @"");
			} else if ([tag isEqualToString:@"disallowedCountry"]) {
				statusText = TGStr_Chat_Giveaway_Info_NotAllowedCountry();
			} else {
				statusText = TGStr_Chat_Giveaway_Info_Participating(channelTitle ?: @"");
			}
			if (ended)
				statusText = [statusText stringByAppendingFormat:@" %@",
					TGStr_Chat_Giveaway_Info_AlmostOver()];
			[out setObject:[NSNumber numberWithBool:ended] forKey:@"ended"];
			[out setObject:tag forKey:@"status"];
			[out setObject:statusText forKey:@"statusText"];
			[out setObject:TGPremiumNumber(status[@"joined_chat_date"]) forKey:@"joinedDate"];
			[out setObject:TGPremiumNumber(status[@"chat_id"]) forKey:@"adminChatId"];
			[out setObject:TGPremiumString(status[@"user_country_code"]) forKey:@"countryCode"];
			completion(out, nil);
			return;
		}

		BOOL winner = [info[@"is_winner"] boolValue];
		BOOL refunded = [info[@"was_refunded"] boolValue];
		NSString *giftCode = TGPremiumString(info[@"gift_code"]);
		long long wonStars = [TGPremiumNumber(info[@"won_star_count"]) longLongValue];
		NSString *statusText = TGStr_Chat_Giveaway_Info_DidntWin();
		if (refunded) {
			statusText = TGStr_Chat_Giveaway_Info_Refunded();
		} else if (winner && giftCode.length) {
			statusText = TGStr_Chat_Giveaway_Info_Won(TGStr_Chat_Giveaway_Info_ViewPrize());
		} else if (winner && wonStars > 0) {
			NSString *starsWord = TGStr_Chat_Giveaway_Info_Stars_Stars((NSInteger)wonStars);
			statusText = TGStr_Chat_Giveaway_Info_Won(starsWord);
		} else if (winner) {
			statusText = [TGStr_Chat_Giveaway_Info_Won(@"")
				stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
		}
		[out setObject:@"" forKey:@"status"];
		[out setObject:[NSNumber numberWithBool:YES] forKey:@"ended"];
		[out setObject:statusText forKey:@"statusText"];
		[out setObject:TGPremiumNumber(info[@"actual_winners_selection_date"])
				forKey:@"winnersDate"];
		[out setObject:TGPremiumNumber(info[@"winner_count"]) forKey:@"winnerCount"];
		[out setObject:TGPremiumNumber(info[@"activation_count"]) forKey:@"activationCount"];
		[out setObject:[NSNumber numberWithBool:winner] forKey:@"winner"];
		[out setObject:[NSNumber numberWithBool:refunded] forKey:@"refunded"];
		[out setObject:giftCode forKey:@"giftCode"];
		[out setObject:[NSNumber numberWithLongLong:wonStars] forKey:@"wonStars"];
		completion(out, nil);
	}];
}

- (void)launchPrepaidGiveaway:(long long)giveawayId
						   inChat:(int64_t)chatId
					  winnerCount:(NSInteger)winnerCount
					  winnersDate:(NSTimeInterval)winnersDate
				   onlyNewMembers:(BOOL)onlyNewMembers
				 hasPublicWinners:(BOOL)hasPublicWinners
					 countryCodes:(NSArray *)countryCodes
				 prizeDescription:(NSString *)prizeDescription
							stars:(long long)stars
					   completion:(void (^)(TDError *))completion {
	NSArray *countries = [countryCodes isKindOfClass:[NSArray class]]
		? countryCodes
		: [NSArray array];
	NSString *description = [prizeDescription isKindOfClass:[NSString class]]
		? prizeDescription
		: @"";
	TDGiveawayParameters *parameters = [[TDGiveawayParameters alloc] initWithBoostedChatId:chatId
																		additionalChatIds:@[]
																	 winnersSelectionDate:(int32_t)winnersDate
																		   onlyNewMembers:onlyNewMembers
																		 hasPublicWinners:hasPublicWinners
																			 countryCodes:countries
																		 prizeDescription:description];
	[self sendFunction:[[TDLaunchPrepaidGiveaway alloc] initWithGiveawayId:giveawayId
																parameters:parameters
															   winnerCount:(int32_t)winnerCount
																 starCount:stars]
		typedCompletion:^(__unused TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)accountGiftCodesWithLimit:(NSInteger)limit
					   completion:(void (^)(NSArray *, TDError *))completion {
	NSInteger count = limit > 0 ? limit : 100;
	if (count > 100)
		count = 100;
	[self sendFunction:[[TDCreatePrivateChat alloc] initWithUserId:777000LL force:NO] typedCompletion:^(TDChat *chat, TDError *error) {
		if (error != nil) {
			if (completion)
				completion(nil, error);
			return;
		}
		[self sendFunction:[[TDGetChatHistory alloc] initWithChatId:chat.identifier fromMessageId:0 offset:0 limit:(int32_t)count onlyLocal:NO]
			typedCompletion:^(TDMessages *first, TDError *firstError) {
				if (firstError != nil) {
					if (completion)
						completion(nil, firstError);
					return;
				}
				NSArray *messages = TGPremiumArray(first.rawJSON[@"messages"]);
				if (messages.count) {
					if (completion)
						completion([self giftCodeEntriesFromMessages:messages], nil);
					return;
				}
				[self sendFunction:[[TDGetChatHistory alloc] initWithChatId:chat.identifier fromMessageId:0 offset:0 limit:(int32_t)count onlyLocal:NO]
					typedCompletion:^(TDMessages *second, TDError *secondError) {
						if (!completion)
							return;
						if (secondError != nil) {
							completion(nil, secondError);
							return;
						}
						completion([self giftCodeEntriesFromMessages:
								TGPremiumArray(second.rawJSON[@"messages"])], nil);
					}];
			}];
	}];
}

- (NSDictionary *)giftCodeEntryFromMessage:(NSDictionary *)message {
	NSDictionary *content = TGPremiumDict(message[@"content"]);
	NSString *tag = TGPremiumTag(content, @"message");
	if (!([tag isEqualToString:@"premiumGiftCode"] ||
			TDGiveawayPrizeKindForTypeName(tag) == TDGiveawayPrizeKindGiveawayPrizeStars))
		return nil;

	NSDictionary *creator = TGPremiumDict(content[@"creator_id"]);
	BOOL creatorIsChat = TDMessageSenderKindForTypeName(TGPremiumString(creator[@"@type"])) == TDMessageSenderKindMessageSenderChat;
	NSNumber *creatorId = creatorIsChat ? TGPremiumNumber(creator[@"chat_id"])
										: TGPremiumNumber(creator[@"user_id"]);
	NSString *creatorName = @"";
	if (creatorIsChat) {
		id title = [self.chatsById[creatorId] objectForKey:@"title"];
		if ([title isKindOfClass:[NSString class]])
			creatorName = title;
	} else {
		id name = [self.usersById objectForKey:creatorId];
		if ([name isKindOfClass:[NSString class]])
			creatorName = name;
	}

	NSDictionary *formatted = TGPremiumDict(content[@"text"]);
	NSString *text = TGPremiumString(formatted[@"text"]);

	return @{
		@"code" : TGPremiumString(content[@"code"]),
		@"months" : TGPremiumNumber(content[@"month_count"]),
		@"days" : TGPremiumNumber(content[@"day_count"]),
		@"stars" : TGPremiumNumber(content[@"star_count"]),
		@"fromGiveaway" : [NSNumber numberWithBool:
				[content[@"is_from_giveaway"] boolValue] ||
			TDGiveawayPrizeKindForTypeName(tag) == TDGiveawayPrizeKindGiveawayPrizeStars],
		@"unclaimed" : [NSNumber numberWithBool:
				[content[@"is_unclaimed"] boolValue]],
		@"creatorId" : creatorId,
		@"creatorIsChat" : [NSNumber numberWithBool:creatorIsChat],
		@"creatorName" : creatorName,
		@"chatId" : TGPremiumNumber(message[@"chat_id"]),
		@"messageId" : TGPremiumNumber(message[@"id"]),
		@"boostedChatId" : TGPremiumNumber(content[@"boosted_chat_id"]),
		@"giveawayMessageId" : TGPremiumNumber(content[@"giveaway_message_id"]),
		@"date" : TGPremiumNumber(message[@"date"]),
		@"text" : text
	};
}

- (NSArray *)giftCodeEntriesFromMessages:(NSArray *)messages {
	NSMutableArray *out = [NSMutableArray array];
	for (id entry in TGPremiumArray(messages)) {
		NSDictionary *message = TGPremiumDict(entry);
		if (!message)
			continue;
		NSDictionary *code = [self giftCodeEntryFromMessage:message];
		if (code)
			[out addObject:code];
	}
	return out;
}

- (NSDictionary *)giveawayEntryFromMessage:(NSDictionary *)message {
	NSDictionary *content = TGPremiumDict(message[@"content"]);
	if (![TGPremiumTag(content, @"message") isEqualToString:@"giveaway"])
		return nil;
	NSDictionary *parameters = TGPremiumDict(content[@"parameters"]);
	NSDictionary *prize = TGPremiumDict(content[@"prize"]);
	NSNumber *chatId = TGPremiumNumber(message[@"chat_id"]);
	id title = [self.chatsById[chatId] objectForKey:@"title"];
	return @{
		@"chatId" : chatId,
		@"chatTitle" : [title isKindOfClass:[NSString class]] ? title : @"",
		@"messageId" : TGPremiumNumber(message[@"id"]),
		@"date" : TGPremiumNumber(message[@"date"]),
		@"winnerCount" : TGPremiumNumber(content[@"winner_count"]),
		@"months" : TGPremiumNumber(prize[@"month_count"]),
		@"stars" : TGPremiumNumber(prize[@"star_count"]),
		@"winnersDate" : TGPremiumNumber(parameters[@"winners_selection_date"])
	};
}

- (void)enteredGiveawaysWithLimit:(NSInteger)limit
					   completion:(void (^)(NSArray *, TDError *))completion {
	NSInteger cap = limit > 0 ? limit : 20;
	[self sendFunction:[[TDGetAvailableChatBoostSlots alloc] init] typedCompletion:^(TDChatBoostSlots *result, TDError *error) {
		if (error != nil) {
			if (completion)
				completion(nil, error);
			return;
		}
		NSMutableArray *chatIds = [NSMutableArray array];
		NSArray *slots = TGPremiumArray(result.rawJSON[@"slots"]);
		for (id entry in slots) {
			NSDictionary *slot = TGPremiumDict(entry);
			NSNumber *chatId = TGPremiumNumber(slot[@"currently_boosted_chat_id"]);
			if ([chatId longLongValue] && ![chatIds containsObject:chatId])
				[chatIds addObject:chatId];
		}
		if (!chatIds.count) {
			if (completion)
				completion([NSArray array], nil);
			return;
		}
		[self collectGiveawayMessagesFromChats:chatIds
										 index:0
									   results:[NSMutableArray array]
										   cap:cap
									completion:completion];
	}];
}

- (void)collectGiveawayMessagesFromChats:(NSArray *)chatIds
								   index:(NSUInteger)index
								 results:(NSMutableArray *)results
									 cap:(NSInteger)cap
							  completion:(void (^)(NSArray *, TDError *))completion {
	if (index >= chatIds.count || (NSInteger)results.count >= cap) {
		[results sortUsingComparator:^NSComparisonResult(id a, id b) {
			long long left = [TGPremiumNumber([a objectForKey:@"date"]) longLongValue];
			long long right = [TGPremiumNumber([b objectForKey:@"date"]) longLongValue];
			if (left == right)
				return NSOrderedSame;
			return left > right ? NSOrderedAscending : NSOrderedDescending;
		}];
		[self attachGiveawayInfoAtIndex:0 entries:results completion:completion];
		return;
	}
	long long chatId = [TGPremiumNumber([chatIds objectAtIndex:index]) longLongValue];
	[self sendFunction:[[TDGetChatHistory alloc] initWithChatId:chatId fromMessageId:0 offset:0 limit:40 onlyLocal:NO]
		typedCompletion:^(TDMessages *history, TDError *error) {
			if (error != nil) {
				if (completion)
					completion(nil, error);
				return;
			}
			for (id entry in TGPremiumArray(history.rawJSON[@"messages"])) {
				NSDictionary *message = TGPremiumDict(entry);
				if (!message)
					continue;
				NSDictionary *giveaway = [self giveawayEntryFromMessage:message];
				if (giveaway && (NSInteger)results.count < cap)
					[results addObject:[NSMutableDictionary
										   dictionaryWithDictionary:giveaway]];
			}
			[self collectGiveawayMessagesFromChats:chatIds
											 index:index + 1
										   results:results
											   cap:cap
										completion:completion];
		}];
}

- (void)attachGiveawayInfoAtIndex:(NSUInteger)index
						  entries:(NSMutableArray *)entries
					   completion:(void (^)(NSArray *, TDError *))completion {
	if (index >= entries.count) {
		if (completion)
			completion(entries, nil);
		return;
	}
	NSMutableDictionary *entry = [entries objectAtIndex:index];
	long long chatId = [TGPremiumNumber([entry objectForKey:@"chatId"]) longLongValue];
	long long messageId = [TGPremiumNumber([entry objectForKey:@"messageId"]) longLongValue];
	[self giveawayInfoForMessage:messageId
						  inChat:chatId
					  completion:^(NSDictionary *info, TDError *error) {
						  if (error != nil) {
							  if (completion)
								  completion(nil, error);
							  return;
						  }
						  [entry addEntriesFromDictionary:info];
						  [self attachGiveawayInfoAtIndex:index + 1 entries:entries completion:completion];
					  }];
}

- (NSArray *)boostSlotsFromResult:(NSDictionary *)result {
	NSMutableArray *out = [NSMutableArray array];
	NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
	for (id entry in TGPremiumArray(result[@"slots"])) {
		NSDictionary *slot = TGPremiumDict(entry);
		if (!slot)
			continue;
		long long chatId = [TGPremiumNumber(slot[@"currently_boosted_chat_id"]) longLongValue];
		long long cooldown = [TGPremiumNumber(slot[@"cooldown_until_date"]) longLongValue];
		[out addObject:@{
			@"slotId" : TGPremiumNumber(slot[@"slot_id"]),
			@"chatId" : [NSNumber numberWithLongLong:chatId],
			@"startDate" : TGPremiumNumber(slot[@"start_date"]),
			@"expirationDate" : TGPremiumNumber(slot[@"expiration_date"]),
			@"cooldownUntil" : [NSNumber numberWithLongLong:cooldown],
			@"free" : [NSNumber numberWithBool:chatId == 0],
			@"reassignable" : [NSNumber numberWithBool:
					TGPremiumBoostSlotIsReassignable(chatId, cooldown, now)]
		}];
	}
	return out;
}

#pragma mark - channel boosts

- (void)chatBoostStatusForChat:(int64_t)chatId
					completion:(void (^)(NSDictionary *, TDError *))completion {
	[self sendFunction:[[TDGetChatBoostStatus alloc] initWithChatId:chatId] typedCompletion:^(TDChatBoostStatus *result, TDError *error) {
		if (!completion)
			return;
		if (error != nil) {
			completion(nil, error);
			return;
		}
		NSDictionary *status = result.rawJSON;
		NSArray *applied = TGPremiumArray(status[@"applied_slot_ids"]);
		double current = [TGPremiumNumber(status[@"current_level_boost_count"]) doubleValue];
		double next = [TGPremiumNumber(status[@"next_level_boost_count"]) doubleValue];
		double have = [TGPremiumNumber(status[@"boost_count"]) doubleValue];

		NSMutableArray *prepaid = [NSMutableArray array];
		for (id entry in TGPremiumArray(status[@"prepaid_giveaways"])) {
			NSDictionary *giveaway = TGPremiumDict(entry);
			if (!giveaway)
				continue;
			NSDictionary *prize = TGPremiumDict(giveaway[@"prize"]);
			[prepaid addObject:@{
				@"id" : TGPremiumInt64(giveaway[@"id"]),
				@"winnerCount" : TGPremiumNumber(giveaway[@"winner_count"]),
				@"boostCount" : TGPremiumNumber(giveaway[@"boost_count"]),
				@"paymentDate" : TGPremiumNumber(giveaway[@"payment_date"]),
				@"prizeMonths" : TGPremiumNumber(prize[@"month_count"]),
				@"prizeStars" : TGPremiumNumber(prize[@"star_count"])
			}];
		}

		completion(@{
			@"level" : TGPremiumNumber(status[@"level"]),
			@"boostCount" : TGPremiumNumber(status[@"boost_count"]),
			@"giftCodeBoostCount" : TGPremiumNumber(status[@"gift_code_boost_count"]),
			@"currentLevelBoostCount" : TGPremiumNumber(status[@"current_level_boost_count"]),
			@"nextLevelBoostCount" : TGPremiumNumber(status[@"next_level_boost_count"]),
			@"premiumMemberCount" : TGPremiumNumber(status[@"premium_member_count"]),
			@"premiumMemberPercentage" : TGPremiumNumber(status[@"premium_member_percentage"]),
			@"progress" : [NSNumber numberWithDouble:TGPremiumBoostProgress(current, next, have)],
			@"boostUrl" : TGPremiumString(status[@"boost_url"]),
			@"appliedSlotIds" : applied,
			@"boosted" : [NSNumber numberWithBool:applied.count > 0],
			@"prepaidGiveaways" : prepaid
		}, nil);
	}];
}

- (void)chatBoostLinkForChat:(int64_t)chatId
				  completion:(void (^)(NSString *, BOOL, TDError *))completion {
	[self sendFunction:[[TDGetChatBoostLink alloc] initWithChatId:chatId] typedCompletion:^(TDChatBoostLink *result, TDError *error) {
		if (!completion)
			return;
		if (error != nil) {
			completion(nil, NO, error);
			return;
		}
		NSDictionary *link = result.rawJSON;
		completion(TGPremiumString(link[@"link"]), [link[@"is_public"] boolValue], nil);
	}];
}

- (void)availableBoostSlotsWithCompletion:(void (^)(NSArray *, TDError *))completion {
	[self sendFunction:[[TDGetAvailableChatBoostSlots alloc] init] typedCompletion:^(TDChatBoostSlots *result, TDError *error) {
		if (!completion)
			return;
		if (error != nil) {
			completion(nil, error);
			return;
		}
		completion([self boostSlotsFromResult:result.rawJSON], nil);
	}];
}

- (void)boostersInChat:(int64_t)chatId
		 onlyGiftCodes:(BOOL)onlyGiftCodes
				offset:(NSString *)offset
				 limit:(NSInteger)limit
			completion:(void (^)(NSDictionary *, TDError *))completion {
	NSString *from = [offset isKindOfClass:[NSString class]] ? offset : @"";
	NSInteger count = limit > 0 ? limit : 50;
	[self sendFunction:[[TDGetChatBoosts alloc] initWithChatId:chatId onlyGiftCodes:onlyGiftCodes offset:from limit:(int32_t)count]
		typedCompletion:^(TDFoundChatBoosts *result, TDError *error) {
			if (!completion)
				return;
			if (error != nil) {
				completion(nil, error);
				return;
			}
			NSDictionary *found = result.rawJSON;
			NSMutableArray *out = [NSMutableArray array];
			for (id entry in TGPremiumArray(found[@"boosts"])) {
				NSDictionary *boost = TGPremiumDict(entry);
				if (!boost)
					continue;
				NSDictionary *source = TGPremiumDict(boost[@"source"]);
				NSString *tag = TGPremiumTag(source, @"chatBoostSource");
				NSNumber *userId = TGPremiumNumber(source[@"user_id"]);
				id name = [self.usersById objectForKey:userId];
				[out addObject:@{
					@"id" : TGPremiumString(boost[@"id"]),
					@"count" : TGPremiumNumber(boost[@"count"]),
					@"startDate" : TGPremiumNumber(boost[@"start_date"]),
					@"expirationDate" : TGPremiumNumber(boost[@"expiration_date"]),
					@"userId" : userId,
					@"name" : [name isKindOfClass:[NSString class]] ? name : @"",
					@"source" : tag,
					@"giftCode" : TGPremiumString(source[@"gift_code"]),
					@"giveawayMessageId" : TGPremiumNumber(source[@"giveaway_message_id"]),
					@"unclaimed" : [NSNumber numberWithBool:
							[source[@"is_unclaimed"] boolValue]]
				}];
			}
			completion(@{
				@"totalCount" : TGPremiumNumber(found[@"total_count"]),
				@"nextOffset" : TGPremiumString(found[@"next_offset"]),
				@"boosts" : out
			}, nil);
		}];
}

- (void)boostFeaturesForChannel:(BOOL)isChannel
					 completion:(void (^)(NSArray *, TDError *))completion {
	[self sendFunction:[[TDGetChatBoostFeatures alloc] initWithIsChannel:isChannel] typedCompletion:^(TDChatBoostFeatures *result, TDError *error) {
		if (!completion)
			return;
		if (error != nil) {
			completion(nil, error);
			return;
		}
		NSMutableArray *out = [NSMutableArray array];
		for (id entry in TGPremiumArray(result.rawJSON[@"features"])) {
			NSDictionary *level = TGPremiumDict(entry);
			if (!level)
				continue;
			NSMutableArray *lines = [NSMutableArray array];
			NSInteger stories = [TGPremiumNumber(level[@"story_per_day_count"]) integerValue];
			if (stories > 0)
				[lines addObject:TGStr_ChannelBoost_Table_StoriesPerDay(stories)];
			NSInteger reactions = [TGPremiumNumber(level[@"custom_emoji_reaction_count"]) integerValue];
			if (reactions > 0)
				[lines addObject:TGStr_ChannelBoost_Table_CustomReactions(reactions)];
			NSInteger titleColors = [TGPremiumNumber(level[@"title_color_count"]) integerValue];
			if (titleColors > 0)
				[lines addObject:TGStr_ChannelBoost_Table_NameColor(titleColors)];
			NSInteger accents = [TGPremiumNumber(level[@"accent_color_count"]) integerValue];
			if (accents > 0)
				[lines addObject:TGStr_ChannelBoost_Table_ProfileColor(accents)];
			NSInteger backgrounds = [TGPremiumNumber(level[@"chat_theme_background_count"]) integerValue];
			if (backgrounds > 0)
				[lines addObject:TGStr_ChannelBoost_Table_Wallpaper(backgrounds)];
			if ([level[@"can_set_custom_background"] boolValue])
				[lines addObject:TGStr_ChannelBoost_Table_CustomWallpaper()];
			if ([level[@"can_set_emoji_status"] boolValue])
				[lines addObject:TGStr_ChannelBoost_Table_EmojiStatus()];
			if ([level[@"can_set_custom_emoji_sticker_set"] boolValue])
				[lines addObject:TGStr_GroupBoost_Table_Group_EmojiPack()];
			if ([level[@"can_recognize_speech"] boolValue])
				[lines addObject:TGStr_GroupBoost_Table_Group_VoiceToText()];
			if ([level[@"can_enable_automatic_translation"] boolValue])
				[lines addObject:TGStr_ChannelBoost_Table_AutoTranslate()];
			[out addObject:@{
				@"level" : TGPremiumNumber(level[@"level"]),
				@"features" : lines
			}];
		}
		completion(out, nil);
	}];
}

#pragma mark - affiliate programs

- (void)connectedAffiliateProgramsWithCompletion:(void (^)(NSArray *, TDError *))completion {
	[self sendFunction:[[TDGetConnectedAffiliatePrograms alloc] initWithAffiliate:[[TDAffiliateTypeCurrentUser alloc] init]
																		   offset:@""
																			limit:20]
		typedCompletion:^(TDConnectedAffiliatePrograms *result, TDError *error) {
			if (!completion)
				return;
			if (error != nil) {
				completion(nil, error);
				return;
			}
			NSMutableArray *out = [NSMutableArray array];
			for (id entry in TGPremiumArray(result.rawJSON[@"programs"])) {
				NSDictionary *program = TGPremiumDict(entry);
				if (!program)
					continue;
				NSDictionary *parameters = TGPremiumDict(program[@"parameters"]);
				[out addObject:@{
					@"botUserId" : TGPremiumInt64(program[@"bot_user_id"]),
					@"commission" : TGPremiumNumber(parameters[@"commission_per_mille"]),
					@"months" : TGPremiumNumber(parameters[@"month_count"]),
					@"url" : TGPremiumString(program[@"url"]),
					@"connectionDate" : TGPremiumNumber(program[@"connection_date"]),
					@"disconnected" : [NSNumber numberWithBool:[program[@"is_disconnected"] boolValue]],
					@"userCount" : TGPremiumInt64(program[@"user_count"]),
					@"revenueStars" : TGPremiumNumber(program[@"revenue_star_count"]),
				}];
			}
			completion(out, nil);
		}];
}

- (void)suggestedAffiliateProgramsWithCompletion:(void (^)(NSArray *, TDError *))completion {
	[self sendFunction:[[TDSearchAffiliatePrograms alloc] initWithAffiliate:[[TDAffiliateTypeCurrentUser alloc] init]
																  sortOrder:[[TDAffiliateProgramSortOrderProfitability alloc] init]
																	 offset:@""
																	  limit:20]
		typedCompletion:^(TDFoundAffiliatePrograms *result, TDError *error) {
			if (!completion)
				return;
			if (error != nil) {
				completion(nil, error);
				return;
			}
			NSMutableArray *out = [NSMutableArray array];
			for (id entry in TGPremiumArray(result.rawJSON[@"programs"])) {
				NSDictionary *found = TGPremiumDict(entry);
				if (!found)
					continue;
				NSDictionary *info = TGPremiumDict(found[@"info"]);
				NSDictionary *parameters = TGPremiumDict(info[@"parameters"]);
				NSDictionary *revenue = TGPremiumDict(info[@"daily_revenue_per_user_amount"]);
				[out addObject:@{
					@"botUserId" : TGPremiumInt64(found[@"bot_user_id"]),
					@"commission" : TGPremiumNumber(parameters[@"commission_per_mille"]),
					@"months" : TGPremiumNumber(parameters[@"month_count"]),
					@"endDate" : TGPremiumNumber(info[@"end_date"]),
					@"dailyRevenuePerUser" : revenue ? TGPremiumNumber(revenue[@"star_count"]) : @0,
				}];
			}
			completion(out, nil);
		}];
}

- (void)connectAffiliateProgramForBot:(int64_t)botUserId
						   completion:(void (^)(NSString *, TDError *))completion {
	[self sendFunction:[[TDConnectAffiliateProgram alloc] initWithAffiliate:[[TDAffiliateTypeCurrentUser alloc] init]
																 botUserId:botUserId]
		typedCompletion:^(TDConnectedAffiliateProgram *result, TDError *error) {
			if (!completion)
				return;
			if (error != nil) {
				completion(nil, error);
				return;
			}
			NSString *url = TGPremiumString(result.rawJSON[@"url"]);
				if (!url.length) {
					completion(nil, TGPremiumFailure(TGStr_Login_UnknownError()));
					return;
				}
				completion(url, nil);
		}];
}

- (void)disconnectAffiliateProgramWithUrl:(NSString *)url
							   completion:(void (^)(TDError *))completion {
	if (!url.length) {
		if (completion)
			completion(TGPremiumFailure(TGStr_Login_UnknownError()));
		return;
	}
	[self sendFunction:[[TDDisconnectAffiliateProgram alloc] initWithAffiliate:[[TDAffiliateTypeCurrentUser alloc] init]
																		  url:url]
		typedCompletion:^(__unused TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

#pragma mark - stars

- (void)starTransactionsWithOffset:(NSString *)offset
							 limit:(NSInteger)limit
						completion:(void (^)(NSDictionary *, TDError *))completion {
	NSDictionary *me = self.me;
	long long myId = [TGPremiumNumber(me[@"id"]) longLongValue];
	NSString *from = [offset isKindOfClass:[NSString class]] ? offset : @"";
	NSInteger count = limit > 0 ? limit : 50;
	[self sendFunction:[[TDGetStarTransactions alloc] initWithOwnerId:[[TDMessageSenderUser alloc] initWithUserId:myId]
													   subscriptionId:@""
															direction:nil
															   offset:from
																limit:(int32_t)count]
		typedCompletion:^(TDStarTransactions *result, TDError *error) {
			if (!completion)
				return;
			if (error != nil) {
				completion(nil, error);
				return;
			}
			NSDictionary *page = result.rawJSON;
			NSMutableArray *out = [NSMutableArray array];
			for (id entry in TGPremiumArray(page[@"transactions"])) {
				NSDictionary *transaction = TGPremiumDict(entry);
				if (!transaction)
					continue;
				NSDictionary *amount = TGPremiumDict(transaction[@"star_amount"]);
				NSDictionary *typeDict = TGPremiumDict(transaction[@"type"]);
				NSString *tag = TGPremiumTag(typeDict, @"starTransactionType");
				NSString *shortType = TGPayShortType(typeDict[@"@type"], @"starTransactionType");
				[out addObject:@{
					@"id" : TGPremiumString(transaction[@"id"]),
					@"stars" : TGPremiumNumber(amount[@"star_count"]),
					@"starsNanos" : @(TGPayStarsNanos(amount)),
					@"refund" : [NSNumber numberWithBool:[transaction[@"is_refund"] boolValue]],
					@"date" : TGPremiumNumber(transaction[@"date"]),
					@"type" : tag,
					@"title" : TGPayHumanType(shortType)
				}];
			}
			NSDictionary *balance = TGPremiumDict(page[@"star_amount"]);
			completion(@{
				@"balance" : TGPremiumNumber(balance[@"star_count"]),
				@"balanceNanos" : @(TGPayStarsNanos(balance)),
				@"nextOffset" : TGPremiumString(page[@"next_offset"]),
				@"transactions" : out
			}, nil);
		}];
}

#pragma mark - voice recognition

- (void)recognizeSpeechInMessage:(int64_t)messageId
						  inChat:(int64_t)chatId
					  completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDRecognizeSpeech alloc] initWithChatId:chatId messageId:messageId]
		typedCompletion:^(__unused TDOk *ok, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)handleUpdateSpeechRecognitionTrial:(NSDictionary *)update {
	NSDictionary *body = TGPremiumDict(update);
	self.speechRecognitionTrialKnown = YES;
	self.speechRecognitionTrialMaxMediaDuration = [TGPremiumNumber(body[@"max_media_duration"]) integerValue];
	self.speechRecognitionTrialWeeklyCount = [TGPremiumNumber(body[@"weekly_count"]) integerValue];
	self.speechRecognitionTrialLeftCount = [TGPremiumNumber(body[@"left_count"]) integerValue];
	self.speechRecognitionTrialNextResetDate = [TGPremiumInt64(body[@"next_reset_date"]) longLongValue];
	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGSpeechRecognitionTrialDidChangeNotification
					  object:nil];
}

- (void)clearSpeechRecognitionTrialForAccountSwitch {
	self.speechRecognitionTrialKnown = NO;
	self.speechRecognitionTrialMaxMediaDuration = 0;
	self.speechRecognitionTrialWeeklyCount = 0;
	self.speechRecognitionTrialLeftCount = 0;
	self.speechRecognitionTrialNextResetDate = 0;
	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGSpeechRecognitionTrialDidChangeNotification
					  object:nil];
}

@end
