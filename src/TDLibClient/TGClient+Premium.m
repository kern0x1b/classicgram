#import "TGClient+Premium.h"
#import "TGNotificationCatalog.h"
#import "TGDateUtils.h"
#import "TGClient+Private.h"
#import "TGClient+TypedAnswer.h"
#import "TGClient+Notifications.h"
#import "TGClient+Payments.h"
#import "TGClient+TDSenders.h"
#import "TGPaymentsDerivation.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDLib.h"

NSString *const TGSpeechRecognitionTrialDidChangeNotification = @"TGSpeechRecognitionTrialDidChangeNotification";

@implementation TGClient (Premium)

#pragma mark - account state

- (BOOL)isPremiumAccount {
	return self.me.isPremium;
}

#pragma mark - limits

- (void)premiumLimit:(TDPremiumLimitType *)limitType
		  completion:(void (^)(TDPremiumLimit *, TDError *))completion {
	[self sendFunction:[[TDGetPremiumLimit alloc] initWithLimitType:limitType] typedCompletion:^(TDPremiumLimit *result, TDError *error) {
		if (!completion)
			return;
		if (error != nil) {
			completion(nil, error);
			return;
		}
		completion(result, nil);
	}];
}

- (void)effectivePremiumLimit:(TDPremiumLimitType *)limitType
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
