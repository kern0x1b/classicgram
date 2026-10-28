#import "TGLoginService.h"
#import "TGClient.h"
#import "TGClient+Account.h"

static id<TGClientAuthenticating> gLoginServiceClient = nil;

@implementation TGLoginService

+ (id<TGClientAuthenticating>)client {
	return gLoginServiceClient ?: [TGClient shared];
}

+ (TGAuthState)authState {
	return [self client].authState;
}

+ (void)guessedCountryCodeWithCompletion:(void (^)(TDText *text, TDError *error))completion {
	[[self client] guessedCountryCodeWithCompletion:completion];
}

+ (void)phoneNumberInfo:(NSString *)phoneNumberPrefix
			 completion:(void (^)(TDPhoneNumberInfo *info, TDError *error))completion {
	[[self client] phoneNumberInfo:phoneNumberPrefix completion:completion];
}

+ (void)startLoginWithPhoneNumber:(NSString *)phoneNumber
				  isCurrentNumber:(BOOL)isCurrentNumber
					   completion:(void (^)(TDError *error, NSInteger retryAfterSeconds))completion {
	[[self client] startLoginWithPhoneNumber:phoneNumber isCurrentNumber:isCurrentNumber
								  completion:completion];
}

+ (void)sendCode:(NSString *)code completion:(void (^)(TDError *error, NSInteger retryAfterSeconds))completion {
	[[self client] sendCode:code completion:completion];
}

+ (void)sendPassword:(NSString *)password completion:(void (^)(TDError *error, NSInteger retryAfterSeconds))completion {
	[[self client] sendPassword:password completion:completion];
}

+ (void)authenticationCodeInfoWithCompletion:(void (^)(TDAuthenticationCodeInfo *info, TDError *error))completion {
	[[self client] authenticationCodeInfoWithCompletion:completion];
}

+ (void)resendAuthenticationCodeWithFailureMessage:(NSString *)verificationFailedMessage
										completion:(void (^)(TDAuthenticationCodeInfo *info, TDError *error, NSInteger retryAfterSeconds))completion {
	id<TGClientAuthenticating> client = [self client];
	[client resendAuthenticationCodeWithFailureMessage:verificationFailedMessage completion:completion];
}

+ (void)reportAuthenticationCodeMissing:(NSString *)mobileNetworkCode
							 completion:(void (^)(TDError *error))completion {
	[[self client] reportAuthenticationCodeMissing:mobileNetworkCode completion:completion];
}

+ (void)registrationTermsWithCompletion:(void (^)(TDTermsOfService *terms, TDError *error))completion {
	[[self client] registrationTermsWithCompletion:completion];
}

+ (void)registerWithFirstName:(NSString *)firstName
					 lastName:(NSString *)lastName
				   completion:(void (^)(TDError *error))completion {
	[[self client] registerWithFirstName:firstName lastName:lastName completion:completion];
}

+ (void)setAuthenticationEmailAddress:(NSString *)emailAddress
						   completion:(void (^)(TDAuthorizationStateWaitEmailCode *state, TDError *error))completion {
	[[self client] setAuthenticationEmailAddress:emailAddress completion:completion];
}

+ (void)checkAuthenticationEmailCode:(NSString *)code
						  completion:(void (^)(TDError *error))completion {
	[[self client] checkAuthenticationEmailCode:code completion:completion];
}

+ (void)authenticationEmailStateWithCompletion:(void (^)(TDAuthorizationStateWaitEmailCode *state, TDError *error))completion {
	[[self client] authenticationEmailStateWithCompletion:completion];
}

+ (void)resetAuthenticationEmailAddressWithCompletion:(void (^)(TDError *error))completion {
	[[self client] resetAuthenticationEmailAddressWithCompletion:completion];
}

+ (void)requestAuthenticationPasswordRecoveryWithCompletion:(void (^)(TDError *error))completion {
	[[self client] requestAuthenticationPasswordRecoveryWithCompletion:completion];
}

+ (void)checkAuthenticationPasswordRecoveryCode:(NSString *)recoveryCode
									 completion:(void (^)(TDError *error))completion {
	[[self client] checkAuthenticationPasswordRecoveryCode:recoveryCode completion:completion];
}

+ (void)recoverAuthenticationPasswordWithCode:(NSString *)recoveryCode
								  newPassword:(NSString *)newPassword
									  newHint:(NSString *)newHint
								   completion:(void (^)(TDError *error))completion {
	id<TGClientAuthenticating> client = [self client];
	[client recoverAuthenticationPasswordWithCode:recoveryCode
									  newPassword:newPassword
										  newHint:newHint
									   completion:completion];
}

+ (void)deleteAccountWithReason:(NSString *)reason
					   password:(NSString *)password
					 completion:(void (^)(TDError *error))completion {
	[[self client] deleteAccountWithReason:reason password:password completion:completion];
}

+ (void)logOutWithCompletion:(void (^)(TDError *error))completion {
	[[self client] logOutWithCompletion:completion];
}

@end
