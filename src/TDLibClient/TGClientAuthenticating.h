#import <Foundation/Foundation.h>
#import "TGAuthState.h"

@class TDAuthenticationCodeInfo;
@class TDAuthorizationStateWaitEmailCode;
@class TDError;
@class TDPhoneNumberInfo;
@class TDTermsOfService;
@class TDText;

NS_ASSUME_NONNULL_BEGIN

@protocol TGClientAuthenticating <NSObject>

@property (nonatomic, readonly) TGAuthState authState;

- (void)startLoginWithPhoneNumber:(NSString *)phoneNumber
				  isCurrentNumber:(BOOL)isCurrentNumber
					   completion:(void (^ _Nullable)(TDError * _Nullable error, NSInteger retryAfterSeconds))completion;

- (void)sendCode:(NSString *)code
	  completion:(void (^ _Nullable)(TDError * _Nullable error, NSInteger retryAfterSeconds))completion;

- (void)sendPassword:(NSString *)password
		  completion:(void (^ _Nullable)(TDError * _Nullable error, NSInteger retryAfterSeconds))completion;

- (void)authenticationCodeInfoWithCompletion:(void (^ _Nullable)(TDAuthenticationCodeInfo * _Nullable info, TDError * _Nullable error))completion;

- (void)resendAuthenticationCodeWithFailureMessage:(NSString *)verificationFailedMessage
										completion:(void (^ _Nullable)(TDAuthenticationCodeInfo * _Nullable info, TDError * _Nullable error, NSInteger retryAfterSeconds))completion;

- (void)registrationTermsWithCompletion:(void (^ _Nullable)(TDTermsOfService * _Nullable terms, TDError * _Nullable error))completion;

- (void)setAuthenticationEmailAddress:(NSString *)emailAddress
						   completion:(void (^ _Nullable)(TDAuthorizationStateWaitEmailCode * _Nullable state, TDError * _Nullable error))completion;

- (void)checkAuthenticationEmailCode:(NSString *)code
						  completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)authenticationEmailStateWithCompletion:(void (^ _Nullable)(TDAuthorizationStateWaitEmailCode * _Nullable state, TDError * _Nullable error))completion;

@end

NS_ASSUME_NONNULL_END
