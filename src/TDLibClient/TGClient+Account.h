#import "TGClient.h"
#import "TGClientAuthenticating.h"

@class TDAudios;
@class TDAuthenticationCodeInfo;
@class TDAuthorizationStateWaitEmailCode;
@class TDChatPhotos;
@class TDCountries;
@class TDEmailAddressAuthenticationCodeInfo;
@class TDError;
@class TDFormattedText;
@class TDPhoneNumberInfo;
@class TDReceivedGifts;
@class TDTermsOfService;
@class TDText;
@class TDUpdateAgeVerificationParameters;
@class TDUpdateFreezeState;
@class TDUpdateTermsOfService;
@class TDUser;
@class TDUserFullInfo;
@class TDUsernames;

NS_ASSUME_NONNULL_BEGIN

extern NSString *const TGFreezeStateDidChangeNotification;
extern NSString *const TGAgeVerificationParametersDidChangeNotification;
extern NSString *const TGTermsOfServiceDidChangeNotification;

@interface TGClient (Account)

- (void)handleUpdateFreezeState:(TDUpdateFreezeState *)update;
- (void)clearFreezeState;

- (void)handleUpdateAgeVerificationParameters:(TDUpdateAgeVerificationParameters *)update;
- (void)clearAgeVerificationParameters;

- (void)handleUpdateTermsOfService:(TDUpdateTermsOfService *)update;
- (void)clearPendingTermsOfService;

- (void)countriesWithCompletion:(void (^ _Nullable)(TDCountries * _Nullable countries, TDError * _Nullable error))completion;

- (void)bioForUser:(int64_t)userId
		completion:(void (^ _Nullable)(TDFormattedText * _Nullable bio, TDError * _Nullable error))completion;

- (void)guessedCountryCodeWithCompletion:(void (^ _Nullable)(TDText * _Nullable text, TDError * _Nullable error))completion;

- (void)phoneNumberInfo:(NSString *)phoneNumberPrefix
			 completion:(void (^ _Nullable)(TDPhoneNumberInfo * _Nullable info, TDError * _Nullable error))completion;

- (void)preferredLanguageForCountry:(NSString *)countryCode
						 completion:(void (^ _Nullable)(TDText * _Nullable text, TDError * _Nullable error))completion;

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

- (void)reportAuthenticationCodeMissing:(NSString *)mobileNetworkCode
							 completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)registrationTermsWithCompletion:(void (^ _Nullable)(TDTermsOfService * _Nullable terms, TDError * _Nullable error))completion;

- (void)registerWithFirstName:(NSString *)firstName
					 lastName:(NSString *)lastName
				   completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)acceptTermsOfService:(NSString *)termsId completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)setAuthenticationEmailAddress:(NSString *)emailAddress
						   completion:(void (^ _Nullable)(TDAuthorizationStateWaitEmailCode * _Nullable state, TDError * _Nullable error))completion;

- (void)checkAuthenticationEmailCode:(NSString *)code
						  completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)authenticationEmailStateWithCompletion:(void (^ _Nullable)(TDAuthorizationStateWaitEmailCode * _Nullable state, TDError * _Nullable error))completion;

- (void)resetAuthenticationEmailAddressWithCompletion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)requestAuthenticationPasswordRecoveryWithCompletion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)checkAuthenticationPasswordRecoveryCode:(NSString *)recoveryCode
									 completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)recoverAuthenticationPasswordWithCode:(NSString *)recoveryCode
								  newPassword:(NSString *)newPassword
									  newHint:(NSString *)newHint
								   completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)sendChangePhoneNumberCode:(NSString *)phoneNumber
					   completion:(void (^ _Nullable)(TDAuthenticationCodeInfo * _Nullable info, TDError * _Nullable error))completion;

- (void)checkChangePhoneNumberCode:(NSString *)code
						completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)resendChangePhoneNumberCodeWithCompletion:(void (^ _Nullable)(TDAuthenticationCodeInfo * _Nullable info, TDError * _Nullable error))completion;

- (void)reportChangePhoneNumberCodeMissing:(nullable NSString *)mobileNetworkCode
								completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)setLoginEmailAddress:(NSString *)emailAddress
				  completion:(void (^ _Nullable)(TDEmailAddressAuthenticationCodeInfo * _Nullable info, TDError * _Nullable error))completion;

- (void)resendLoginEmailAddressCodeWithCompletion:(void (^ _Nullable)(TDEmailAddressAuthenticationCodeInfo * _Nullable info, TDError * _Nullable error))completion;

- (void)checkLoginEmailAddressCode:(NSString *)code completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)sendEmailAddressVerificationCode:(NSString *)emailAddress
							  completion:(void (^ _Nullable)(TDEmailAddressAuthenticationCodeInfo * _Nullable info, TDError * _Nullable error))completion;

- (void)resendEmailAddressVerificationCodeWithCompletion:(void (^ _Nullable)(TDEmailAddressAuthenticationCodeInfo * _Nullable info, TDError * _Nullable error))completion;

- (void)checkEmailAddressVerificationCode:(NSString *)code completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)usernamesWithCompletion:(void (^ _Nullable)(TDUsernames * _Nullable usernames, TDError * _Nullable error))completion;

- (void)setUsername:(NSString *)username
			 active:(BOOL)active
		 completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)reorderActiveUsernames:(NSArray<NSString *> *)usernames completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)setProfilePhotoAtPath:(NSString *)path completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)setProfilePhotoAtPath:(NSString *)path
					   public:(BOOL)isPublic
				   completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)profilePhotosWithCompletion:(void (^ _Nullable)(TDChatPhotos * _Nullable photos, TDError * _Nullable error))completion;

- (void)deleteProfilePhoto:(long long)photoId completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)publicLinkWithCompletion:(void (^ _Nullable)(NSString * _Nullable url, NSInteger expiresIn, TDError * _Nullable error))completion;

- (void)setBirthdateDay:(NSInteger)day
				  month:(NSInteger)month
				   year:(NSInteger)year
			 completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)clearBirthdateWithCompletion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)setPersonalChat:(int64_t)chatId completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)accountInfoWithCompletion:(void (^ _Nullable)(TDUser * _Nullable user, TDError * _Nullable error))completion;

- (void)profileInfoWithCompletion:(void (^ _Nullable)(TDUser * _Nullable user, TDUserFullInfo * _Nullable fullInfo, TDError * _Nullable error))completion;

- (void)setFirstName:(NSString *)firstName
			lastName:(NSString *)lastName
		  completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)setBio:(NSString *)bio completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)profileAudiosForUser:(int64_t)userId
					  offset:(NSInteger)offset
					   limit:(NSInteger)limit
				  completion:(void (^ _Nullable)(TDAudios * _Nullable audios, TDError * _Nullable error))completion;

- (void)addProfileAudioAtPath:(NSString *)path
						title:(NSString *)title
					performer:(NSString *)performer
					 duration:(NSInteger)duration
				   completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)removeProfileAudioFileId:(long long)fileId completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)setProfileAudioFileId:(long long)fileId
				  afterFileId:(long long)afterFileId
				   completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)setAccountTtlDays:(NSInteger)days completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)logOutWithCompletion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)setUsername:(NSString *)username completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

- (void)clearLocalDatabaseWithCompletion:(void (^ _Nullable)(long long freed, TDError * _Nullable error))completion;

- (void)giftsForUser:(int64_t)userId completion:(void (^ _Nullable)(TDReceivedGifts * _Nullable gifts, TDError * _Nullable error))completion;

- (void)premiumStateWithCompletion:(void (^ _Nullable)(NSString * _Nullable state, TDError * _Nullable error))completion;

- (void)sendCode:(NSString *)code;

- (void)sendPassword:(NSString *)password;

- (void)deleteAccountWithReason:(NSString *)reason
					   password:(NSString *)password
					 completion:(void (^ _Nullable)(TDError * _Nullable error))completion;

@end

NS_ASSUME_NONNULL_END
