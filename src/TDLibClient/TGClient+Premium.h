#import "TGClient.h"
#import "TGClient+TDSenders.h"

@class TDError;
@class TDPremiumLimit;
@class TDPremiumLimitType;
@class TDUpdateSpeechRecognitionTrial;

NS_ASSUME_NONNULL_BEGIN

extern NSString *const TGSpeechRecognitionTrialDidChangeNotification;

@interface TGClient (Premium)

#pragma mark - account state

- (BOOL)isPremiumAccount;

#pragma mark - limits

- (void)premiumLimit:(TDPremiumLimitType *)limitType
		  completion:(void (^_Nullable)(TDPremiumLimit *_Nullable limit, TDError *_Nullable error))completion;

- (void)effectivePremiumLimit:(TDPremiumLimitType *)limitType
				   completion:(void (^ _Nullable)(NSInteger value, TDError * _Nullable error))completion;

#pragma mark - gifting premium

- (void)premiumGiftPaymentOptionsWithCompletion:(void (^ _Nullable)(NSArray * _Nullable options, TDError * _Nullable error))completion;

#pragma mark - voice recognition

- (void)handleUpdateSpeechRecognitionTrial:(TDUpdateSpeechRecognitionTrial *)update;
- (void)clearSpeechRecognitionTrialForAccountSwitch;

@end

NS_ASSUME_NONNULL_END
