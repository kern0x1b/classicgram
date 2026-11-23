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
