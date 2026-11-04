#import "TGClient+Premium.h"
#import "TGNotificationCatalog.h"
#import "TGDateUtils.h"
#import "TGClient+Private.h"
#import "TGClient+TypedAnswer.h"
#import "TGClient+Notifications.h"
#import "TGClient+Payments.h"
#import "TGClient+TDSenders.h"
#import "TGPremiumDerivation.h"
#import "TGPaymentsDerivation.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDLib.h"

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

@implementation TGClient (Premium)

#pragma mark - account state

- (BOOL)isPremiumAccount {
	NSDictionary *me = self.me;
	return [me isKindOfClass:[NSDictionary class]] &&
		[me[@"is_premium"] boolValue];
}

#pragma mark - limits

- (void)premiumLimit:(NSString *)limitType
		  completion:(void (^)(TDPremiumLimit *, TDError *))completion {
	NSString *type = TGPremiumFullType(limitType, @"premiumLimitType");
	if (!type) {
		if (completion)
			completion(nil, TGPremiumFailure(TGStr_Login_UnknownError()));
		return;
	}
	TDPremiumLimitType *limitTypeObject = [TDPremiumLimitType objectWithTypeName:type];
	[self sendFunction:[[TDGetPremiumLimit alloc] initWithLimitType:limitTypeObject] typedCompletion:^(TDPremiumLimit *result, TDError *error) {
		if (!completion)
			return;
		if (error != nil) {
			completion(nil, error);
			return;
		}
		completion(result, nil);
	}];
}

- (void)effectivePremiumLimit:(NSString *)limitType
				   completion:(void (^)(NSInteger, TDError *))completion {
	BOOL premium = [self isPremiumAccount];
	[self premiumLimit:limitType completion:^(TDPremiumLimit *limit, TDError *error) {
		if (!completion)
			return;
		if (error != nil) {
			completion(0, error);
			return;
		}
		completion(premium ? limit.premiumValue : limit.defaultValue, nil);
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

#pragma mark - voice recognition

- (void)handleUpdateSpeechRecognitionTrial:(TDUpdateSpeechRecognitionTrial *)update {
	self.speechRecognitionTrialKnown = YES;
	self.speechRecognitionTrialMaxMediaDuration = update.maxMediaDuration;
	self.speechRecognitionTrialWeeklyCount = update.weeklyCount;
	self.speechRecognitionTrialLeftCount = update.leftCount;
	self.speechRecognitionTrialNextResetDate = update.nextResetDate;
	[TGSpeechRecognitionTrialDidChange postObject:nil];
}

- (void)clearSpeechRecognitionTrialForAccountSwitch {
	self.speechRecognitionTrialKnown = NO;
	self.speechRecognitionTrialMaxMediaDuration = 0;
	self.speechRecognitionTrialWeeklyCount = 0;
	self.speechRecognitionTrialLeftCount = 0;
	self.speechRecognitionTrialNextResetDate = 0;
	[TGSpeechRecognitionTrialDidChange postObject:nil];
}

@end
