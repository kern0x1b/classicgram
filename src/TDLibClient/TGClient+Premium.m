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
#import "TDOptionValueBoolean.h"
#import "TDOptionValueInteger.h"
#import "TDGetPremiumState.h"
#import "TDPremiumState.h"
#import "TDPremiumStatePaymentOption.h"
#import "TDPremiumPaymentOption.h"
#import "TDGetPremiumLimit.h"
#import "TDPremiumLimit.h"
#import "TDPremiumLimitType.h"
#import "TDGetPremiumFeatures.h"
#import "TDPremiumFeatures.h"
#import "TDPremiumFeature.h"
#import "TDPremiumSourceSettings.h"
#import "TDGetBusinessFeatures.h"
#import "TDBusinessFeatures.h"
#import "TDBusinessFeature.h"
#import "TDViewPremiumFeature.h"
#import "TDGetPremiumInfoSticker.h"
#import "TDSticker.h"
#import "TDFile.h"
#import "TDThumbnail.h"
#import "TDFormattedText.h"
#import "TDCheckPremiumGiftCode.h"
#import "TDPremiumGiftCodeInfo.h"
#import "TDApplyPremiumGiftCode.h"
#import "TDGetPremiumGiftPaymentOptions.h"
#import "TDPremiumGiftPaymentOptions.h"
#import "TDPremiumGiftPaymentOption.h"
#import "TDGetGiveawayInfo.h"
#import "TDGiveawayInfo.h"
#import "TDGiveawayInfoOngoing.h"
#import "TDGiveawayInfoCompleted.h"
#import "TDGiveawayParticipantStatus.h"
#import "TDGiveawayParticipantStatusAlreadyWasMember.h"
#import "TDGiveawayParticipantStatusAdministrator.h"
#import "TDGiveawayParticipantStatusDisallowedCountry.h"
#import "TDGiveawayPrize.h"
#import "TDGiveawayPrizePremium.h"
#import "TDGiveawayPrizeStars.h"
#import "TDLaunchPrepaidGiveaway.h"
#import "TDGiveawayParameters.h"
#import "TDGetChatBoostStatus.h"
#import "TDChatBoostStatus.h"
#import "TDPrepaidGiveaway.h"
#import "TDGetChatBoostLink.h"
#import "TDChatBoostLink.h"
#import "TDCreatePrivateChat.h"
#import "TDChat.h"
#import "TDGetChatHistory.h"
#import "TDMessages.h"
#import "TDMessage.h"
#import "TDMessageContent.h"
#import "TDMessagePremiumGiftCode.h"
#import "TDMessageGiveaway.h"
#import "TDMessageGiveawayPrizeStars.h"
#import "TDGetAvailableChatBoostSlots.h"
#import "TDChatBoostSlots.h"
#import "TDChatBoostSlot.h"
#import "TDGetChatBoosts.h"
#import "TDFoundChatBoosts.h"
#import "TDChatBoost.h"
#import "TDChatBoostSource.h"
#import "TDChatBoostSourcePremium.h"
#import "TDChatBoostSourceGiftCode.h"
#import "TDChatBoostSourceGiveaway.h"
#import "TDGetChatBoostFeatures.h"
#import "TDChatBoostFeatures.h"
#import "TDChatBoostLevelFeatures.h"
#import "TDGetConnectedAffiliatePrograms.h"
#import "TDConnectedAffiliatePrograms.h"
#import "TDConnectedAffiliateProgram.h"
#import "TDAffiliateProgramParameters.h"
#import "TDSearchAffiliatePrograms.h"
#import "TDFoundAffiliatePrograms.h"
#import "TDFoundAffiliateProgram.h"
#import "TDAffiliateProgramInfo.h"
#import "TDAffiliateTypeCurrentUser.h"
#import "TDAffiliateProgramSortOrderProfitability.h"
#import "TDConnectAffiliateProgram.h"
#import "TDDisconnectAffiliateProgram.h"
#import "TDGetStarTransactions.h"
#import "TDStarTransactions.h"
#import "TDStarTransaction.h"
#import "TDStarTransactionType.h"
#import "TDStarAmount.h"
#import "TDMessageSender.h"
#import "TDMessageSenderUser.h"
#import "TDMessageSenderChat.h"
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

static NSDictionary *TGPremiumDict(id value) {
	return [value isKindOfClass:[NSDictionary class]] ? value : nil;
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

static NSNumber *TGPremiumOptionValue(TDOptionValue *option) {
	if ([option isKindOfClass:[TDOptionValueInteger class]])
		return @(((TDOptionValueInteger *)option).value);
	if ([option isKindOfClass:[TDOptionValueBoolean class]])
		return @(((TDOptionValueBoolean *)option).value);
	return nil;
}

static int64_t TGPremiumSenderId(TDMessageSender *sender, BOOL *isChat) {
	*isChat = [sender isKindOfClass:[TDMessageSenderChat class]];
	if (*isChat)
		return ((TDMessageSenderChat *)sender).chatId;
	if ([sender isKindOfClass:[TDMessageSenderUser class]])
		return ((TDMessageSenderUser *)sender).userId;
	return 0;
}

static int32_t TGPremiumPrizeMonths(TDGiveawayPrize *prize) {
	return [prize isKindOfClass:[TDGiveawayPrizePremium class]] ? ((TDGiveawayPrizePremium *)prize).monthCount : 0;
}

static int64_t TGPremiumPrizeStars(TDGiveawayPrize *prize) {
	return [prize isKindOfClass:[TDGiveawayPrizeStars class]] ? ((TDGiveawayPrizeStars *)prize).starCount : 0;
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
		completion(TGPremiumOptionValue(option), nil);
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
		NSMutableDictionary *out = [NSMutableDictionary dictionary];
		[out setObject:[NSNumber numberWithBool:active] forKey:@"active"];
		[out setObject:result.state.text ?: @"" forKey:@"text"];
		[out setObject:(active ? TGStr_Stars_Subscription_Active() : @"") forKey:@"expiresText"];

		NSMutableArray *options = [NSMutableArray array];
		for (TDPremiumStatePaymentOption *wrapper in result.paymentOptions) {
			TDPremiumPaymentOption *option = wrapper.paymentOption;
			if (!option)
				continue;
			[options addObject:@{
				@"currency" : option.currency ?: @"",
				@"amount" : @(option.amount),
				@"months" : @(option.monthCount),
				@"discount" : @(option.discountPercentage),
				@"current" : @(wrapper.isCurrent),
				@"upgrade" : @(wrapper.isUpgrade),
				@"storeProductId" : option.storeProductId ?: @""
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
		NSString *tag = TGPremiumTag(result.type.typeName, @"premiumLimitType");
		if (!tag.length)
			tag = limitType;
		completion(@{
			@"type" : tag,
			@"title" : TGPremiumLimitTitle(tag),
			@"default" : @(result.defaultValue),
			@"premium" : @(result.premiumValue)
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
		for (TDPremiumFeature *feature in result.features) {
			NSString *tag = TGPremiumTag(feature.typeName, @"premiumFeature");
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
		for (TDBusinessFeature *feature in result.features) {
			NSString *tag = TGPremiumTag(feature.typeName, @"businessFeature");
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
		completion(@{
			@"fileId" : @(result.sticker.identifier),
			@"thumbnailFileId" : @(result.thumbnail.file.identifier),
			@"emoji" : result.emoji ?: @"",
			@"width" : @(result.width),
			@"height" : @(result.height)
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
		BOOL creatorIsChat = NO;
		int64_t creatorId = TGPremiumSenderId(result.creatorId, &creatorIsChat);
		completion(@{
			@"code" : code,
			@"creatorId" : @(creatorId),
			@"creatorIsChat" : @(creatorIsChat),
			@"creationDate" : @(result.creationDate),
			@"fromGiveaway" : @(result.isFromGiveaway),
			@"giveawayMessageId" : @(result.giveawayMessageId),
			@"months" : @(result.monthCount),
			@"days" : @(result.dayCount),
			@"userId" : @(result.userId),
			@"useDate" : @(result.useDate),
			@"used" : @(result.useDate > 0)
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
		for (TDPremiumGiftPaymentOption *option in result.options) {
			if (option.starCount <= 0)
				continue;
			[out addObject:@{
				@"months" : @(option.monthCount),
				@"stars" : @(option.starCount),
				@"discount" : @(option.discountPercentage),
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
		BOOL ongoing = [result isKindOfClass:[TDGiveawayInfoOngoing class]];
		TDGiveawayInfoOngoing *running = ongoing ? (TDGiveawayInfoOngoing *)result : nil;
		TDGiveawayInfoCompleted *finished = [result isKindOfClass:[TDGiveawayInfoCompleted class]] ? (TDGiveawayInfoCompleted *)result : nil;
		NSMutableDictionary *out = [NSMutableDictionary dictionary];
		[out setObject:[NSNumber numberWithBool:ongoing] forKey:@"ongoing"];
		[out setObject:@(ongoing ? running.creationDate : finished.creationDate) forKey:@"creationDate"];

		if (ongoing) {
			TDGiveawayParticipantStatus *status = running.status;
			NSString *tag = TGPremiumTag(status.typeName, @"giveawayParticipantStatus");
			BOOL ended = running.isEnded;
			NSString *channelTitle = [self titleForChatId:chatId];
			int32_t joinedChatDate = 0;
			int64_t adminChatId = 0;
			NSString *countryCode = @"";
			if ([status isKindOfClass:[TDGiveawayParticipantStatusAlreadyWasMember class]])
				joinedChatDate = ((TDGiveawayParticipantStatusAlreadyWasMember *)status).joinedChatDate;
			else if ([status isKindOfClass:[TDGiveawayParticipantStatusAdministrator class]])
				adminChatId = ((TDGiveawayParticipantStatusAdministrator *)status).chatId;
			else if ([status isKindOfClass:[TDGiveawayParticipantStatusDisallowedCountry class]])
				countryCode = ((TDGiveawayParticipantStatusDisallowedCountry *)status).userCountryCode ?: @"";
			NSString *statusText;
			if ([tag isEqualToString:@"alreadyWasMember"]) {
				NSString *joinedDate = TGPremiumShortDate(joinedChatDate);
				statusText = TGStr_Chat_Giveaway_Info_NotAllowedJoinedEarly(joinedDate);
			} else if ([tag isEqualToString:@"administrator"]) {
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
			[out setObject:@(joinedChatDate) forKey:@"joinedDate"];
			[out setObject:@(adminChatId) forKey:@"adminChatId"];
			[out setObject:countryCode forKey:@"countryCode"];
			completion(out, nil);
			return;
		}

		BOOL winner = finished.isWinner;
		BOOL refunded = finished.wasRefunded;
		NSString *giftCode = finished.giftCode ?: @"";
		long long wonStars = finished.wonStarCount;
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
		[out setObject:@(finished.actualWinnersSelectionDate) forKey:@"winnersDate"];
		[out setObject:@(finished.winnerCount) forKey:@"winnerCount"];
		[out setObject:@(finished.activationCount) forKey:@"activationCount"];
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
				NSArray *messages = first.messages;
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
						completion([self giftCodeEntriesFromMessages:second.messages], nil);
					}];
			}];
	}];
}

- (NSDictionary *)giftCodeEntryFromMessage:(TDMessage *)message {
	TDMessageContent *content = message.content;
	NSString *tag = TGPremiumTag(content.typeName, @"message");
	if (!([tag isEqualToString:@"premiumGiftCode"] ||
			TDGiveawayPrizeKindForTypeName(tag) == TDGiveawayPrizeKindGiveawayPrizeStars))
		return nil;

	TDMessagePremiumGiftCode *gift = [content isKindOfClass:[TDMessagePremiumGiftCode class]] ? (TDMessagePremiumGiftCode *)content : nil;
	TDMessageGiveawayPrizeStars *prize = [content isKindOfClass:[TDMessageGiveawayPrizeStars class]] ? (TDMessageGiveawayPrizeStars *)content : nil;
	BOOL creatorIsChat = NO;
	NSNumber *creatorId = @(TGPremiumSenderId(gift.creatorId, &creatorIsChat));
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

	return @{
		@"code" : gift.code ?: @"",
		@"months" : @(gift.monthCount),
		@"days" : @(gift.dayCount),
		@"stars" : @(prize.starCount),
		@"fromGiveaway" : @(gift.isFromGiveaway ||
				TDGiveawayPrizeKindForTypeName(tag) == TDGiveawayPrizeKindGiveawayPrizeStars),
		@"unclaimed" : @(gift.isUnclaimed || prize.isUnclaimed),
		@"creatorId" : creatorId,
		@"creatorIsChat" : @(creatorIsChat),
		@"creatorName" : creatorName,
		@"chatId" : @(message.chatId),
		@"messageId" : @(message.identifier),
		@"boostedChatId" : @(prize.boostedChatId),
		@"giveawayMessageId" : @(prize.giveawayMessageId),
		@"date" : @(message.date),
		@"text" : gift.text.text ?: @""
	};
}

- (NSArray *)giftCodeEntriesFromMessages:(NSArray *)messages {
	NSMutableArray *out = [NSMutableArray array];
	for (TDMessage *message in messages) {
		NSDictionary *code = [self giftCodeEntryFromMessage:message];
		if (code)
			[out addObject:code];
	}
	return out;
}

- (NSDictionary *)giveawayEntryFromMessage:(TDMessage *)message {
	TDMessageGiveaway *content = [message.content isKindOfClass:[TDMessageGiveaway class]] ? (TDMessageGiveaway *)message.content : nil;
	if (!content)
		return nil;
	NSNumber *chatId = @(message.chatId);
	id title = [self.chatsById[chatId] objectForKey:@"title"];
	return @{
		@"chatId" : chatId,
		@"chatTitle" : [title isKindOfClass:[NSString class]] ? title : @"",
		@"messageId" : @(message.identifier),
		@"date" : @(message.date),
		@"winnerCount" : @(content.winnerCount),
		@"months" : @(TGPremiumPrizeMonths(content.prize)),
		@"stars" : @(TGPremiumPrizeStars(content.prize)),
		@"winnersDate" : @(content.parameters.winnersSelectionDate)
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
		for (TDChatBoostSlot *slot in result.slots) {
			NSNumber *chatId = @(slot.currentlyBoostedChatId);
			if (slot.currentlyBoostedChatId && ![chatIds containsObject:chatId])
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
			for (TDMessage *message in history.messages) {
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

- (NSArray *)boostSlotsFromResult:(TDChatBoostSlots *)result {
	NSMutableArray *out = [NSMutableArray array];
	NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
	for (TDChatBoostSlot *slot in result.slots) {
		int64_t chatId = slot.currentlyBoostedChatId;
		int64_t cooldown = slot.cooldownUntilDate;
		[out addObject:@{
			@"slotId" : @(slot.slotId),
			@"chatId" : @(chatId),
			@"startDate" : @(slot.startDate),
			@"expirationDate" : @(slot.expirationDate),
			@"cooldownUntil" : @(cooldown),
			@"free" : @(chatId == 0),
			@"reassignable" : @(TGPremiumBoostSlotIsReassignable(chatId, cooldown, now))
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
		NSArray *applied = result.appliedSlotIds ?: @[];
		double current = result.currentLevelBoostCount;
		double next = result.nextLevelBoostCount;
		double have = result.boostCount;

		NSMutableArray *prepaid = [NSMutableArray array];
		for (TDPrepaidGiveaway *giveaway in result.prepaidGiveaways) {
			[prepaid addObject:@{
				@"id" : @(giveaway.identifier),
				@"winnerCount" : @(giveaway.winnerCount),
				@"boostCount" : @(giveaway.boostCount),
				@"paymentDate" : @(giveaway.paymentDate),
				@"prizeMonths" : @(TGPremiumPrizeMonths(giveaway.prize)),
				@"prizeStars" : @(TGPremiumPrizeStars(giveaway.prize))
			}];
		}

		completion(@{
			@"level" : @(result.level),
			@"boostCount" : @(result.boostCount),
			@"giftCodeBoostCount" : @(result.giftCodeBoostCount),
			@"currentLevelBoostCount" : @(result.currentLevelBoostCount),
			@"nextLevelBoostCount" : @(result.nextLevelBoostCount),
			@"premiumMemberCount" : @(result.premiumMemberCount),
			@"premiumMemberPercentage" : @(result.premiumMemberPercentage),
			@"progress" : [NSNumber numberWithDouble:TGPremiumBoostProgress(current, next, have)],
			@"boostUrl" : result.boostUrl ?: @"",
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
		completion(result.link ?: @"", result.isPublic, nil);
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
		completion([self boostSlotsFromResult:result], nil);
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
			NSMutableArray *out = [NSMutableArray array];
			for (TDChatBoost *boost in result.boosts) {
				TDChatBoostSource *source = boost.source;
				int64_t userId = 0;
				NSString *giftCode = @"";
				int64_t giveawayMessageId = 0;
				BOOL unclaimed = NO;
				if ([source isKindOfClass:[TDChatBoostSourcePremium class]]) {
					userId = ((TDChatBoostSourcePremium *)source).userId;
				} else if ([source isKindOfClass:[TDChatBoostSourceGiftCode class]]) {
					userId = ((TDChatBoostSourceGiftCode *)source).userId;
					giftCode = ((TDChatBoostSourceGiftCode *)source).giftCode ?: @"";
				} else if ([source isKindOfClass:[TDChatBoostSourceGiveaway class]]) {
					TDChatBoostSourceGiveaway *giveaway = (TDChatBoostSourceGiveaway *)source;
					userId = giveaway.userId;
					giftCode = giveaway.giftCode ?: @"";
					giveawayMessageId = giveaway.giveawayMessageId;
					unclaimed = giveaway.isUnclaimed;
				}
				NSNumber *userIdNumber = @(userId);
				id name = [self.usersById objectForKey:userIdNumber];
				[out addObject:@{
					@"id" : boost.identifier ?: @"",
					@"count" : @(boost.count),
					@"startDate" : @(boost.startDate),
					@"expirationDate" : @(boost.expirationDate),
					@"userId" : userIdNumber,
					@"name" : [name isKindOfClass:[NSString class]] ? name : @"",
					@"source" : TGPremiumTag(source.typeName, @"chatBoostSource"),
					@"giftCode" : giftCode,
					@"giveawayMessageId" : @(giveawayMessageId),
					@"unclaimed" : @(unclaimed)
				}];
			}
			completion(@{
				@"totalCount" : @(result.totalCount),
				@"nextOffset" : result.nextOffset ?: @"",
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
		for (TDChatBoostLevelFeatures *level in result.features) {
			NSMutableArray *lines = [NSMutableArray array];
			if (level.storyPerDayCount > 0)
				[lines addObject:TGStr_ChannelBoost_Table_StoriesPerDay(level.storyPerDayCount)];
			if (level.customEmojiReactionCount > 0)
				[lines addObject:TGStr_ChannelBoost_Table_CustomReactions(level.customEmojiReactionCount)];
			if (level.titleColorCount > 0)
				[lines addObject:TGStr_ChannelBoost_Table_NameColor(level.titleColorCount)];
			if (level.accentColorCount > 0)
				[lines addObject:TGStr_ChannelBoost_Table_ProfileColor(level.accentColorCount)];
			if (level.chatThemeBackgroundCount > 0)
				[lines addObject:TGStr_ChannelBoost_Table_Wallpaper(level.chatThemeBackgroundCount)];
			if (level.canSetCustomBackground)
				[lines addObject:TGStr_ChannelBoost_Table_CustomWallpaper()];
			if (level.canSetEmojiStatus)
				[lines addObject:TGStr_ChannelBoost_Table_EmojiStatus()];
			if (level.canSetCustomEmojiStickerSet)
				[lines addObject:TGStr_GroupBoost_Table_Group_EmojiPack()];
			if (level.canRecognizeSpeech)
				[lines addObject:TGStr_GroupBoost_Table_Group_VoiceToText()];
			if (level.canEnableAutomaticTranslation)
				[lines addObject:TGStr_ChannelBoost_Table_AutoTranslate()];
			[out addObject:@{
				@"level" : @(level.level),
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
			for (TDConnectedAffiliateProgram *program in result.programs) {
				TDAffiliateProgramParameters *parameters = program.parameters;
				[out addObject:@{
					@"botUserId" : @(program.botUserId),
					@"commission" : @(parameters.commissionPerMille),
					@"months" : @(parameters.monthCount),
					@"url" : program.url ?: @"",
					@"connectionDate" : @(program.connectionDate),
					@"disconnected" : @(program.isDisconnected),
					@"userCount" : @(program.userCount),
					@"revenueStars" : @(program.revenueStarCount)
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
			for (TDFoundAffiliateProgram *found in result.programs) {
				TDAffiliateProgramInfo *info = found.info;
				TDAffiliateProgramParameters *parameters = info.parameters;
				TDStarAmount *revenue = info.dailyRevenuePerUserAmount;
				[out addObject:@{
					@"botUserId" : @(found.botUserId),
					@"commission" : @(parameters.commissionPerMille),
					@"months" : @(parameters.monthCount),
					@"endDate" : @(info.endDate),
					@"dailyRevenuePerUser" : revenue ? @(revenue.starCount) : @0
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
			NSString *url = result.url;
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
			NSMutableArray *out = [NSMutableArray array];
			for (TDStarTransaction *transaction in result.transactions) {
				TDStarTransactionType *typeObject = transaction.type;
				NSString *tag = TGPremiumTag(typeObject.typeName, @"starTransactionType");
				NSString *shortType = TGPayShortType(typeObject.typeName, @"starTransactionType");
				[out addObject:@{
					@"id" : transaction.identifier ?: @"",
					@"stars" : @(transaction.starAmount.starCount),
					@"starsNanos" : @(transaction.starAmount.nanostarCount),
					@"refund" : @(transaction.isRefund),
					@"date" : @(transaction.date),
					@"type" : tag,
					@"title" : TGPayHumanType(shortType)
				}];
			}
			completion(@{
				@"balance" : @(result.starAmount.starCount),
				@"balanceNanos" : @(result.starAmount.nanostarCount),
				@"nextOffset" : result.nextOffset ?: @"",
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
