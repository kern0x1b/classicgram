#import "TGClient+Private.h"
#import "TGClient+Account.h"
#import "TGClient+ChatState.h"
#import "TGClient+Network.h"
#import "TGClient+Storage.h"
#import "TGClient+TypedAnswer.h"
#import "TGClient+WebLinks.h"
#import "TGDateUtils.h"
#import "TGFloodWaitMessage.h"
#import "TGFlattenNetwork.h"
#import "TGFlattenTranslationAnswer.h"
#import "TGInternalLinkUsername.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDAccountTtl.h"
#import "TDAddProfileAudio.h"
#import "TDAgeVerificationParameters.h"
#import "TDAcceptTermsOfService.h"
#import "TDAudios.h"
#import "TDAuthenticationCodeInfo.h"
#import "TDAuthorizationState.h"
#import "TDAuthorizationStateWaitCode.h"
#import "TDAuthorizationStateWaitEmailCode.h"
#import "TDAuthorizationStateWaitRegistration.h"
#import "TDBirthdate.h"
#import "TDCheckAuthenticationCode.h"
#import "TDCheckAuthenticationEmailCode.h"
#import "TDCheckAuthenticationPassword.h"
#import "TDCheckAuthenticationPasswordRecoveryCode.h"
#import "TDCheckEmailAddressVerificationCode.h"
#import "TDCheckLoginEmailAddressCode.h"
#import "TDCheckPhoneNumberCode.h"
#import "TDChatPhotos.h"
#import "TDCountries.h"
#import "TDDeleteAccount.h"
#import "TDDeleteProfilePhoto.h"
#import "TDEmailAddressAuthenticationCode.h"
#import "TDEmailAddressAuthenticationCodeInfo.h"
#import "TDError.h"
#import "TDFormattedText.h"
#import "TDGetAuthorizationState.h"
#import "TDGetCountries.h"
#import "TDGetCountryCode.h"
#import "TDGetMe.h"
#import "TDGetPhoneNumberInfo.h"
#import "TDGetPreferredCountryLanguage.h"
#import "TDGetReceivedGifts.h"
#import "TDGetUserFullInfo.h"
#import "TDGetUserLink.h"
#import "TDGetUserProfileAudios.h"
#import "TDGetUserProfilePhotos.h"
#import "TDInputAudio.h"
#import "TDInputChatPhotoStatic.h"
#import "TDInputFileLocal.h"
#import "TDLogOut.h"
#import "TDMessageSenderUser.h"
#import "TDOk.h"
#import "TDOptionValue.h"
#import "TDPhoneNumberAuthenticationSettings.h"
#import "TDPhoneNumberCodeTypeChange.h"
#import "TDPhoneNumberInfo.h"
#import "TDRecoverAuthenticationPassword.h"
#import "TDRegisterUser.h"
#import "TDReceivedGifts.h"
#import "TDRemoveProfileAudio.h"
#import "TDReorderActiveUsernames.h"
#import "TDReportAuthenticationCodeMissing.h"
#import "TDReportPhoneNumberCodeMissing.h"
#import "TDRequestAuthenticationPasswordRecovery.h"
#import "TDResendAuthenticationCode.h"
#import "TDResendCodeReasonUserRequest.h"
#import "TDResendCodeReasonVerificationFailed.h"
#import "TDResendEmailAddressVerificationCode.h"
#import "TDResendLoginEmailAddressCode.h"
#import "TDResendPhoneNumberCode.h"
#import "TDResetAuthenticationEmailAddress.h"
#import "TDSendEmailAddressVerificationCode.h"
#import "TDSendPhoneNumberCode.h"
#import "TDSetAccountTtl.h"
#import "TDSetAuthenticationEmailAddress.h"
#import "TDSetAuthenticationPhoneNumber.h"
#import "TDSetBio.h"
#import "TDSetBirthdate.h"
#import "TDSetLoginEmailAddress.h"
#import "TDSetName.h"
#import "TDSetPersonalChat.h"
#import "TDSetProfileAudioPosition.h"
#import "TDSetProfilePhoto.h"
#import "TDSetUsername.h"
#import "TDTermsOfService.h"
#import "TDToggleUsernameIsActive.h"
#import "TDUpdateAgeVerificationParameters.h"
#import "TDUpdateFreezeState.h"
#import "TDUpdateTermsOfService.h"
#import "TDUser.h"
#import "TDUserFullInfo.h"
#import "TDUserLink.h"
#import "TDUsernames.h"
#import "TDText.h"

static TDError *TGAccountFailure(NSString *message) {
	return [[TDError alloc] initWithCode:400 message:message];
}

static NSInteger TGAccountRetrySeconds(TDError *error) {
	if (error.code != 429)
		return -1;
	return TGFloodWaitSecondsFromMessage(error.message);
}

static TDPhoneNumberAuthenticationSettings *TGAccountPhoneSettings(BOOL isCurrentNumber) {
	return [[TDPhoneNumberAuthenticationSettings alloc] initWithAllowFlashCall:NO
															   allowMissedCall:NO
														  isCurrentPhoneNumber:isCurrentNumber
														 hasUnknownPhoneNumber:NO
														  allowSmsRetrieverApi:NO
												 firebaseAuthenticationSettings:nil
														  authenticationTokens:@[]];
}

@interface TGClient (AccountInternal)
- (void)authorizationStateOfKind:(TDAuthorizationStateKind)kind
					  completion:(void (^)(TDAuthorizationState *state, TDError *error))completion;
- (void)currentUserWithCompletion:(void (^)(TDUser *user, TDError *error))completion;
@end

NSString *const TGFreezeStateDidChangeNotification = @"TGFreezeStateDidChangeNotification";
NSString *const TGAgeVerificationParametersDidChangeNotification =
	@"TGAgeVerificationParametersDidChangeNotification";
NSString *const TGTermsOfServiceDidChangeNotification = @"TGTermsOfServiceDidChangeNotification";

@implementation TGClient (Account)

#pragma mark - frozen account

- (void)handleUpdateFreezeState:(TDUpdateFreezeState *)update {
	self.frozen = update.isFrozen;
	self.freezingDate = update.freezingDate;
	self.freezeDeletionDate = update.deletionDate;
	self.freezeAppealLink = update.appealLink;
	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGFreezeStateDidChangeNotification
						  object:nil];
}

- (void)clearFreezeState {
	self.frozen = NO;
	self.freezingDate = 0;
	self.freezeDeletionDate = 0;
	self.freezeAppealLink = nil;
	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGFreezeStateDidChangeNotification
						  object:nil];
}

#pragma mark - age verification

- (void)handleUpdateAgeVerificationParameters:(TDUpdateAgeVerificationParameters *)update {
	TDAgeVerificationParameters *parameters = update.parameters;
	self.ageVerificationRequired = parameters != nil;
	self.ageVerificationMinAge = parameters.minAge;
	self.ageVerificationBotUsername = parameters.verificationBotUsername;
	self.ageVerificationCountry = parameters.country;
	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGAgeVerificationParametersDidChangeNotification
						  object:nil];
}

- (void)clearAgeVerificationParameters {
	self.ageVerificationRequired = NO;
	self.ageVerificationMinAge = 0;
	self.ageVerificationBotUsername = nil;
	self.ageVerificationCountry = nil;
	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGAgeVerificationParametersDidChangeNotification
						  object:nil];
}

#pragma mark - terms of service update

- (void)handleUpdateTermsOfService:(TDUpdateTermsOfService *)update {
	TDTermsOfService *terms = update.termsOfService;
	self.pendingTermsOfServiceId = update.termsOfServiceId;
	self.pendingTermsOfServiceText = terms.text.text;
	self.pendingTermsOfServiceEntities = TGFlattenTranslationEntities(terms.text.entities);
	self.pendingTermsOfServiceMinAge = terms.minUserAge;
	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGTermsOfServiceDidChangeNotification
					  object:nil];
}

- (void)clearPendingTermsOfService {
	self.pendingTermsOfServiceId = nil;
	self.pendingTermsOfServiceText = nil;
	self.pendingTermsOfServiceEntities = nil;
	self.pendingTermsOfServiceMinAge = 0;
	[[NSNotificationCenter defaultCenter]
		postNotificationName:TGTermsOfServiceDidChangeNotification
					  object:nil];
}

#pragma mark - countries and phone numbers

- (void)countriesWithCompletion:(void (^)(TDCountries *, TDError *))completion {
	[self sendFunction:[[TDGetCountries alloc] init]
	   typedCompletion:^(TDCountries *countries, TDError *error) {
		   if (completion)
			   completion(countries, error);
	   }];
}

- (void)bioForUser:(int64_t)userId
		completion:(void (^)(TDFormattedText *, TDError *))completion {
	[self sendFunction:[[TDGetUserFullInfo alloc] initWithUserId:userId]
	   typedCompletion:^(TDUserFullInfo *info, TDError *error) {
		   if (!completion)
			   return;
		   if (error) {
			   completion(nil, error);
			   return;
		   }
		   if (!info.bio) {
			   completion(nil, TGAccountFailure(@"missingBio"));
			   return;
		   }
		   completion(info.bio, nil);
	   }];
}

- (void)guessedCountryCodeWithCompletion:(void (^)(TDText *, TDError *))completion {
	[self sendFunction:[[TDGetCountryCode alloc] init]
	   typedCompletion:^(TDText *text, TDError *error) {
		   if (completion)
			   completion(text, error);
	   }];
}

- (void)phoneNumberInfo:(NSString *)phoneNumberPrefix
			 completion:(void (^)(TDPhoneNumberInfo *, TDError *))completion {
	[self sendFunction:[[TDGetPhoneNumberInfo alloc] initWithPhoneNumberPrefix:phoneNumberPrefix ?: @""]
	   typedCompletion:^(TDPhoneNumberInfo *info, TDError *error) {
		   if (completion)
			   completion(info, error);
	   }];
}

- (void)preferredLanguageForCountry:(NSString *)countryCode
						 completion:(void (^)(TDText *, TDError *))completion {
	[self sendFunction:[[TDGetPreferredCountryLanguage alloc] initWithCountryCode:countryCode ?: @""]
	   typedCompletion:^(TDText *text, TDError *error) {
		   if (completion)
			   completion(text, error);
	   }];
}

#pragma mark - login: phone number and code

- (void)startLoginWithPhoneNumber:(NSString *)phoneNumber
				  isCurrentNumber:(BOOL)isCurrentNumber
					   completion:(void (^)(TDError *, NSInteger))completion {
	[self sendFunction:[[TDSetAuthenticationPhoneNumber alloc] initWithPhoneNumber:phoneNumber ?: @""
																			settings:TGAccountPhoneSettings(isCurrentNumber)]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (completion)
			   completion(error, TGAccountRetrySeconds(error));
	   }];
}

- (void)authorizationStateOfKind:(TDAuthorizationStateKind)kind
					  completion:(void (^)(TDAuthorizationState *, TDError *))completion {
	[self sendFunction:[[TDGetAuthorizationState alloc] init]
	   typedCompletion:^(TDAuthorizationState *state, TDError *error) {
		   if (!completion)
			   return;
		   if (error) {
			   completion(nil, error);
			   return;
		   }
		   if (state.kind != kind) {
			   completion(nil, TGAccountFailure(@"unexpectedAuthorizationState"));
			   return;
		   }
		   completion(state, nil);
	   }];
}

- (void)sendCode:(NSString *)code completion:(void (^)(TDError *, NSInteger))completion {
	[self sendFunction:[[TDCheckAuthenticationCode alloc] initWithCode:code ?: @""]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (completion)
			   completion(error, TGAccountRetrySeconds(error));
	   }];
}

- (void)sendPassword:(NSString *)password completion:(void (^)(TDError *, NSInteger))completion {
	[self sendFunction:[[TDCheckAuthenticationPassword alloc] initWithPassword:password ?: @""]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (completion)
			   completion(error, TGAccountRetrySeconds(error));
	   }];
}

- (void)authenticationCodeInfoWithCompletion:(void (^)(TDAuthenticationCodeInfo *, TDError *))completion {
	[self authorizationStateOfKind:TDAuthorizationStateKindAuthorizationStateWaitCode
						completion:^(TDAuthorizationState *state, TDError *error) {
							if (!completion)
								return;
							if (error) {
								completion(nil, error);
								return;
							}
							TDAuthenticationCodeInfo *info = ((TDAuthorizationStateWaitCode *)state).codeInfo;
							if (!info) {
								completion(nil, TGAccountFailure(@"missingCodeInfo"));
								return;
							}
							completion(info, nil);
						}];
}

- (void)resendAuthenticationCodeWithFailureMessage:(NSString *)verificationFailedMessage
										completion:(void (^)(TDAuthenticationCodeInfo *, TDError *, NSInteger))completion {
	TDResendCodeReason *reason = verificationFailedMessage.length
		? [[TDResendCodeReasonVerificationFailed alloc] initWithErrorMessage:verificationFailedMessage]
		: [[TDResendCodeReasonUserRequest alloc] init];

	__weak TGClient *weakSelf = self;
	[self sendFunction:[[TDResendAuthenticationCode alloc] initWithReason:reason]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (error) {
			   if (completion)
				   completion(nil, error, TGAccountRetrySeconds(error));
			   return;
		   }
		   [weakSelf authenticationCodeInfoWithCompletion:^(TDAuthenticationCodeInfo *info, TDError *infoError) {
			   if (completion)
				   completion(info, infoError, -1);
		   }];
	   }];
}

- (void)reportAuthenticationCodeMissing:(NSString *)mobileNetworkCode
							 completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDReportAuthenticationCodeMissing alloc] initWithMobileNetworkCode:mobileNetworkCode ?: @""]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (completion)
			   completion(error);
	   }];
}

#pragma mark - login: registration

- (void)registrationTermsWithCompletion:(void (^)(TDTermsOfService *, TDError *))completion {
	[self authorizationStateOfKind:TDAuthorizationStateKindAuthorizationStateWaitRegistration
						completion:^(TDAuthorizationState *state, TDError *error) {
							if (!completion)
								return;
							if (error) {
								completion(nil, error);
								return;
							}
							TDTermsOfService *terms = ((TDAuthorizationStateWaitRegistration *)state).termsOfService;
							if (!terms) {
								completion(nil, TGAccountFailure(@"missingTermsOfService"));
								return;
							}
							completion(terms, nil);
						}];
}

- (void)registerWithFirstName:(NSString *)firstName
					 lastName:(NSString *)lastName
				   completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDRegisterUser alloc] initWithFirstName:firstName ?: @""
														lastName:lastName ?: @""
											 disableNotification:NO]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (completion)
			   completion(error);
	   }];
}

- (void)acceptTermsOfService:(NSString *)termsId completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDAcceptTermsOfService alloc] initWithTermsOfServiceId:termsId ?: @""]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (completion)
			   completion(error);
	   }];
}

#pragma mark - login: email address as second factor

- (void)setAuthenticationEmailAddress:(NSString *)emailAddress
						   completion:(void (^)(TDAuthorizationStateWaitEmailCode *, TDError *))completion {
	__weak TGClient *weakSelf = self;
	[self sendFunction:[[TDSetAuthenticationEmailAddress alloc] initWithEmailAddress:emailAddress ?: @""]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (error) {
			   if (completion)
				   completion(nil, error);
			   return;
		   }
		   [weakSelf authenticationEmailStateWithCompletion:completion];
	   }];
}

- (void)checkAuthenticationEmailCode:(NSString *)code
						  completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDCheckAuthenticationEmailCode alloc]
						   initWithCode:[[TDEmailAddressAuthenticationCode alloc] initWithCode:code ?: @""]]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (completion)
			   completion(error);
	   }];
}

- (void)authenticationEmailStateWithCompletion:(void (^)(TDAuthorizationStateWaitEmailCode *, TDError *))completion {
	[self authorizationStateOfKind:TDAuthorizationStateKindAuthorizationStateWaitEmailCode
						completion:^(TDAuthorizationState *state, TDError *error) {
							if (!completion)
								return;
							if (error) {
								completion(nil, error);
								return;
							}
							completion((TDAuthorizationStateWaitEmailCode *)state, nil);
						}];
}

- (void)resetAuthenticationEmailAddressWithCompletion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDResetAuthenticationEmailAddress alloc] init]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (completion)
			   completion(error);
	   }];
}

#pragma mark - login: forgotten two-step password

- (void)requestAuthenticationPasswordRecoveryWithCompletion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDRequestAuthenticationPasswordRecovery alloc] init]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (completion)
			   completion(error);
	   }];
}

- (void)checkAuthenticationPasswordRecoveryCode:(NSString *)recoveryCode
									 completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDCheckAuthenticationPasswordRecoveryCode alloc] initWithRecoveryCode:recoveryCode ?: @""]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (completion)
			   completion(error);
	   }];
}

- (void)recoverAuthenticationPasswordWithCode:(NSString *)recoveryCode
								  newPassword:(NSString *)newPassword
									  newHint:(NSString *)newHint
								   completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDRecoverAuthenticationPassword alloc] initWithRecoveryCode:recoveryCode ?: @""
																	   tdNewPassword:newPassword ?: @""
																		   tdNewHint:newHint ?: @""]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (completion)
			   completion(error);
	   }];
}

#pragma mark - changing our own phone number

- (void)sendChangePhoneNumberCode:(NSString *)phoneNumber
					   completion:(void (^)(TDAuthenticationCodeInfo *, TDError *))completion {
	[self sendFunction:[[TDSendPhoneNumberCode alloc] initWithPhoneNumber:phoneNumber ?: @""
																 settings:TGAccountPhoneSettings(NO)
																	 type:[[TDPhoneNumberCodeTypeChange alloc] init]]
	   typedCompletion:^(TDAuthenticationCodeInfo *info, TDError *error) {
		   if (completion)
			   completion(info, error);
	   }];
}

- (void)checkChangePhoneNumberCode:(NSString *)code
						completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDCheckPhoneNumberCode alloc] initWithCode:code ?: @""]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (completion)
			   completion(error);
	   }];
}

- (void)resendChangePhoneNumberCodeWithCompletion:(void (^)(TDAuthenticationCodeInfo *, TDError *))completion {
	[self sendFunction:[[TDResendPhoneNumberCode alloc] initWithReason:[[TDResendCodeReasonUserRequest alloc] init]]
	   typedCompletion:^(TDAuthenticationCodeInfo *info, TDError *error) {
		   if (completion)
			   completion(info, error);
	   }];
}

- (void)reportChangePhoneNumberCodeMissing:(NSString *)mobileNetworkCode
								completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDReportPhoneNumberCodeMissing alloc] initWithMobileNetworkCode:mobileNetworkCode ?: @""]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (completion)
			   completion(error);
	   }];
}

#pragma mark - login email address, from Settings

- (void)setLoginEmailAddress:(NSString *)emailAddress
				  completion:(void (^)(TDEmailAddressAuthenticationCodeInfo *, TDError *))completion {
	[self sendFunction:[[TDSetLoginEmailAddress alloc] initWithTdNewLoginEmailAddress:emailAddress ?: @""]
	   typedCompletion:^(TDEmailAddressAuthenticationCodeInfo *info, TDError *error) {
		   if (completion)
			   completion(info, error);
	   }];
}

- (void)resendLoginEmailAddressCodeWithCompletion:(void (^)(TDEmailAddressAuthenticationCodeInfo *, TDError *))completion {
	[self sendFunction:[[TDResendLoginEmailAddressCode alloc] init]
	   typedCompletion:^(TDEmailAddressAuthenticationCodeInfo *info, TDError *error) {
		   if (completion)
			   completion(info, error);
	   }];
}

- (void)checkLoginEmailAddressCode:(NSString *)code completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDCheckLoginEmailAddressCode alloc]
						   initWithCode:[[TDEmailAddressAuthenticationCode alloc] initWithCode:code ?: @""]]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (completion)
			   completion(error);
	   }];
}

#pragma mark - generic email verification

- (void)sendEmailAddressVerificationCode:(NSString *)emailAddress
							  completion:(void (^)(TDEmailAddressAuthenticationCodeInfo *, TDError *))completion {
	[self sendFunction:[[TDSendEmailAddressVerificationCode alloc] initWithEmailAddress:emailAddress ?: @""]
	   typedCompletion:^(TDEmailAddressAuthenticationCodeInfo *info, TDError *error) {
		   if (completion)
			   completion(info, error);
	   }];
}

- (void)resendEmailAddressVerificationCodeWithCompletion:(void (^)(TDEmailAddressAuthenticationCodeInfo *, TDError *))completion {
	[self sendFunction:[[TDResendEmailAddressVerificationCode alloc] init]
	   typedCompletion:^(TDEmailAddressAuthenticationCodeInfo *info, TDError *error) {
		   if (completion)
			   completion(info, error);
	   }];
}

- (void)checkEmailAddressVerificationCode:(NSString *)code completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDCheckEmailAddressVerificationCode alloc] initWithCode:code ?: @""]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (completion)
			   completion(error);
	   }];
}

#pragma mark - our own profile

- (void)currentUserWithCompletion:(void (^)(TDUser *, TDError *))completion {
	[self sendFunction:[[TDGetMe alloc] init]
	   typedCompletion:^(TDUser *user, TDError *error) {
		   if (completion)
			   completion(user, error);
	   }];
}

- (void)usernamesWithCompletion:(void (^)(TDUsernames *, TDError *))completion {
	[self currentUserWithCompletion:^(TDUser *user, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(nil, error);
			return;
		}
		if (!user.usernames) {
			completion(nil, TGAccountFailure(@"missingUsernames"));
			return;
		}
		completion(user.usernames, nil);
	}];
}

- (void)setUsername:(NSString *)username
			 active:(BOOL)active
		 completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDToggleUsernameIsActive alloc] initWithUsername:username ?: @"" isActive:active]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (completion)
			   completion(error);
	   }];
}

- (void)reorderActiveUsernames:(NSArray<NSString *> *)usernames completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDReorderActiveUsernames alloc] initWithUsernames:usernames ?: @[]]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (completion)
			   completion(error);
	   }];
}

- (void)setProfilePhotoAtPath:(NSString *)path completion:(void (^)(TDError *))completion {
	[self setProfilePhotoAtPath:path public:NO completion:completion];
}

- (void)setProfilePhotoAtPath:(NSString *)path
					   public:(BOOL)isPublic
				   completion:(void (^)(TDError *))completion {
	if (!path.length) {
		if (completion)
			completion(TGAccountFailure(@"emptyPhotoPath"));
		return;
	}
	TDInputChatPhoto *photo = [[TDInputChatPhotoStatic alloc]
		initWithPhoto:[[TDInputFileLocal alloc] initWithPath:path]];
	[self sendFunction:[[TDSetProfilePhoto alloc] initWithPhoto:photo isPublic:isPublic]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (completion)
			   completion(error);
	   }];
}

- (void)profilePhotosWithCompletion:(void (^)(TDChatPhotos *, TDError *))completion {
	__weak TGClient *weakSelf = self;
	[self currentUserWithCompletion:^(TDUser *user, TDError *error) {
		if (error) {
			if (completion)
				completion(nil, error);
			return;
		}
		[weakSelf sendFunction:[[TDGetUserProfilePhotos alloc] initWithUserId:user.identifier offset:0 limit:100]
			   typedCompletion:^(TDChatPhotos *photos, TDError *photosError) {
				   if (completion)
					   completion(photos, photosError);
			   }];
	}];
}

- (void)deleteProfilePhoto:(long long)photoId completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDDeleteProfilePhoto alloc] initWithProfilePhotoId:photoId]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (completion)
			   completion(error);
	   }];
}

- (void)publicLinkWithCompletion:(void (^)(NSString *, NSInteger, TDError *))completion {
	[self sendFunction:[[TDGetUserLink alloc] init]
	   typedCompletion:^(TDUserLink *link, TDError *error) {
		   if (!completion)
			   return;
		   if (error) {
			   completion(nil, 0, error);
			   return;
		   }
		   NSString *url = link.url;
		   NSInteger expiresIn = link.expiresIn;
		   NSString *username = TGUsernameInInternalPublicChatLink(url);
		   if (!username) {
			   completion(url, expiresIn, nil);
			   return;
		   }
		   [self publicLinkForUsername:username completion:^(NSString *httpLink, TDError *linkError) {
			   if (linkError) {
				   completion(nil, 0, linkError);
				   return;
			   }
			   completion(httpLink.length ? httpLink : url, expiresIn, nil);
		   }];
	   }];
}

- (void)setBirthdateDay:(NSInteger)day
				  month:(NSInteger)month
				   year:(NSInteger)year
			 completion:(void (^)(TDError *))completion {
	if (day < 1 || day > 31 || month < 1 || month > 12) {
		if (completion)
			completion(TGAccountFailure(@"invalidBirthdate"));
		return;
	}
	[self sendFunction:[[TDSetBirthdate alloc] initWithBirthdate:[[TDBirthdate alloc] initWithDay:(int32_t)day
																							month:(int32_t)month
																							 year:(int32_t)year]]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (completion)
			   completion(error);
	   }];
}

- (void)clearBirthdateWithCompletion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDSetBirthdate alloc] initWithBirthdate:nil]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (completion)
			   completion(error);
	   }];
}

- (void)setPersonalChat:(int64_t)chatId completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDSetPersonalChat alloc] initWithChatId:chatId]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (completion)
			   completion(error);
	   }];
}

- (void)accountInfoWithCompletion:(void (^)(TDUser *, TDError *))completion {
	[self currentUserWithCompletion:completion];
}

- (void)profileInfoWithCompletion:(void (^)(TDUser *, TDUserFullInfo *, TDError *))completion {
	__weak TGClient *weakSelf = self;
	[self currentUserWithCompletion:^(TDUser *user, TDError *error) {
		if (error) {
			if (completion)
				completion(nil, nil, error);
			return;
		}
		[weakSelf sendFunction:[[TDGetUserFullInfo alloc] initWithUserId:user.identifier]
			   typedCompletion:^(TDUserFullInfo *fullInfo, TDError *fullError) {
				   if (!completion)
					   return;
				   if (fullError) {
					   completion(nil, nil, fullError);
					   return;
				   }
				   completion(user, fullInfo, nil);
			   }];
	}];
}

- (void)setFirstName:(NSString *)firstName
			lastName:(NSString *)lastName
		  completion:(void (^)(TDError *))completion {
	if (!firstName.length) {
		if (completion)
			completion(TGAccountFailure(@"emptyFirstName"));
		return;
	}
	[self sendFunction:[[TDSetName alloc] initWithFirstName:firstName lastName:lastName ?: @""]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (completion)
			   completion(error);
	   }];
}

- (void)setBio:(NSString *)bio completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDSetBio alloc] initWithBio:bio ?: @""]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (completion)
			   completion(error);
	   }];
}

#pragma mark - profile audio

- (void)profileAudiosForUser:(int64_t)userId
					  offset:(NSInteger)offset
					   limit:(NSInteger)limit
				  completion:(void (^)(TDAudios *, TDError *))completion {
	[self sendFunction:[[TDGetUserProfileAudios alloc] initWithUserId:userId
															   offset:(int32_t)offset
																limit:(int32_t)(limit > 0 ? limit : 20)]
	   typedCompletion:^(TDAudios *audios, TDError *error) {
		   if (completion)
			   completion(audios, error);
	   }];
}

- (void)addProfileAudioAtPath:(NSString *)path
						title:(NSString *)title
					performer:(NSString *)performer
					 duration:(NSInteger)duration
				   completion:(void (^)(TDError *))completion {
	if (!path.length) {
		if (completion)
			completion(TGAccountFailure(@"emptyAudioPath"));
		return;
	}
	TDInputAudio *audio = [[TDInputAudio alloc] initWithAudio:[[TDInputFileLocal alloc] initWithPath:path]
										  albumCoverThumbnail:nil
													 duration:(int32_t)duration
														title:title ?: @""
													performer:performer ?: @""];
	[self sendFunction:[[TDAddProfileAudio alloc] initWithAudio:audio]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (completion)
			   completion(error);
	   }];
}

- (void)removeProfileAudioFileId:(long long)fileId completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDRemoveProfileAudio alloc] initWithFileId:(int32_t)fileId]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (completion)
			   completion(error);
	   }];
}

- (void)setProfileAudioFileId:(long long)fileId
				  afterFileId:(long long)afterFileId
				   completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDSetProfileAudioPosition alloc] initWithFileId:(int32_t)fileId
															 afterFileId:(int32_t)afterFileId]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (completion)
			   completion(error);
	   }];
}

- (void)setAccountTtlDays:(NSInteger)days completion:(void (^)(TDError *))completion {
	if (days <= 0) {
		if (completion)
			completion(TGAccountFailure(@"invalidAccountTtl"));
		return;
	}
	[self sendFunction:[[TDSetAccountTtl alloc] initWithTtl:[[TDAccountTtl alloc] initWithDays:(int32_t)days]]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (completion)
			   completion(error);
	   }];
}

- (void)logOutWithCompletion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDLogOut alloc] init]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (completion)
			   completion(error);
	   }];
}

- (void)setUsername:(NSString *)username completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDSetUsername alloc] initWithUsername:username ?: @""]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (completion)
			   completion(error);
	   }];
}

- (void)clearLocalDatabaseWithCompletion:(void (^)(long long, TDError *))completion {
	[self.chatsById removeAllObjects];
	[self rebuildChats];
	[self clearAllCacheWithCompletion:completion];
}

- (void)giftsForUser:(int64_t)userId completion:(void (^)(TDReceivedGifts *, TDError *))completion {
	[self sendFunction:[[TDGetReceivedGifts alloc] initWithBusinessConnectionId:@""
																		ownerId:[[TDMessageSenderUser alloc] initWithUserId:userId]
																   collectionId:0
																 excludeUnsaved:NO
																  excludeSaved:NO
															   excludeUnlimited:NO
															  excludeUpgradable:NO
														   excludeNonUpgradable:NO
															 excludeUpgraded:NO
														   excludeWithoutColors:NO
																 excludeHosted:NO
																   sortByPrice:NO
																	   offset:@""
																		limit:100]
	   typedCompletion:^(TDReceivedGifts *gifts, TDError *error) {
		   if (completion)
			   completion(gifts, error);
	   }];
}

- (void)premiumStateWithCompletion:(void (^)(NSString *, TDError *))completion {
	[self currentUserWithCompletion:^(TDUser *user, TDError *error) {
		if (error) {
			if (completion)
				completion(nil, error);
			return;
		}
		if (!user.isPremium) {
			if (completion)
				completion(nil, nil);
			return;
		}
		[self optionNamed:@"premium_expiration_date"
			   completion:^(TDOptionValue *value, TDError *optionError) {
				   if (!completion)
					   return;
				   if (optionError) {
					   completion(nil, optionError);
					   return;
				   }
				   NSNumber *until = TGNetworkOptionNumber(value);
				   if (!until) {
					   completion(nil, TGAccountFailure(@"missingPremiumExpiration"));
					   return;
				   }
				   if (until.doubleValue <= 0) {
					   completion(TGStr_Stars_Subscription_Active(), nil);
					   return;
				   }
				   completion([NSString stringWithFormat:@"%@ %@",
								  TGStr_Stars_Transaction_Subscription_Status_Expires(),
								  [TGDateUtils stringForFullDate:(int)until.doubleValue]],
					   nil);
			   }];
	}];
}

- (void)sendCode:(NSString *)code {
	[self sendFunction:[[TDCheckAuthenticationCode alloc] initWithCode:code ?: @""] typedCompletion:nil];
}

- (void)sendPassword:(NSString *)password {
	[self sendFunction:[[TDCheckAuthenticationPassword alloc] initWithPassword:password ?: @""] typedCompletion:nil];
}

- (void)deleteAccountWithReason:(NSString *)reason
					   password:(NSString *)password
					 completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDDeleteAccount alloc] initWithReason:reason ?: @"" password:password ?: @""]
	   typedCompletion:^(TDOk *result, TDError *error) {
		   if (completion)
			   completion(error);
	   }];
}

@end
