#import <Foundation/Foundation.h>
#import "TGAuthState.h"
#import "TGClientAuthenticating.h"

@class TDAuthenticationCodeInfo;
@class TDAuthorizationStateWaitEmailCode;
@class TDError;
@class TDPhoneNumberInfo;
@class TDTermsOfService;
@class TDText;

@interface TGLoginService : NSObject

+ (id<TGClientAuthenticating>)client;

+ (TGAuthState)authState;

+ (void)guessedCountryCodeWithCompletion:(void (^)(TDText *text, TDError *error))completion;

+ (void)phoneNumberInfo:(NSString *)phoneNumberPrefix
			 completion:(void (^)(TDPhoneNumberInfo *info, TDError *error))completion;

+ (void)startLoginWithPhoneNumber:(NSString *)phoneNumber
				  isCurrentNumber:(BOOL)isCurrentNumber
					   completion:(void (^)(TDError *error, NSInteger retryAfterSeconds))completion;

+ (void)sendCode:(NSString *)code completion:(void (^)(TDError *error, NSInteger retryAfterSeconds))completion;

+ (void)sendPassword:(NSString *)password completion:(void (^)(TDError *error, NSInteger retryAfterSeconds))completion;

+ (void)authenticationCodeInfoWithCompletion:(void (^)(TDAuthenticationCodeInfo *info, TDError *error))completion;

+ (void)resendAuthenticationCodeWithFailureMessage:(NSString *)verificationFailedMessage
										completion:(void (^)(TDAuthenticationCodeInfo *info, TDError *error, NSInteger retryAfterSeconds))completion;

+ (void)reportAuthenticationCodeMissing:(NSString *)mobileNetworkCode
							 completion:(void (^)(TDError *error))completion;

+ (void)registrationTermsWithCompletion:(void (^)(TDTermsOfService *terms, TDError *error))completion;

+ (void)registerWithFirstName:(NSString *)firstName
					 lastName:(NSString *)lastName
				   completion:(void (^)(TDError *error))completion;

+ (void)setAuthenticationEmailAddress:(NSString *)emailAddress
						   completion:(void (^)(TDAuthorizationStateWaitEmailCode *state, TDError *error))completion;

+ (void)checkAuthenticationEmailCode:(NSString *)code
						  completion:(void (^)(TDError *error))completion;

+ (void)authenticationEmailStateWithCompletion:(void (^)(TDAuthorizationStateWaitEmailCode *state, TDError *error))completion;

+ (void)resetAuthenticationEmailAddressWithCompletion:(void (^)(TDError *error))completion;

+ (void)requestAuthenticationPasswordRecoveryWithCompletion:(void (^)(TDError *error))completion;

+ (void)checkAuthenticationPasswordRecoveryCode:(NSString *)recoveryCode
									 completion:(void (^)(TDError *error))completion;

+ (void)recoverAuthenticationPasswordWithCode:(NSString *)recoveryCode
								  newPassword:(NSString *)newPassword
									  newHint:(NSString *)newHint
								   completion:(void (^)(TDError *error))completion;

+ (void)deleteAccountWithReason:(NSString *)reason
					   password:(NSString *)password
					 completion:(void (^)(TDError *error))completion;

+ (void)logOutWithCompletion:(void (^)(TDError *error))completion;

@end
