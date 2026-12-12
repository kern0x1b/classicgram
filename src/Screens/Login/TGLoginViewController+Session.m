#import "TGLoginViewControllerInternal.h"

// Forwards the login step state to TGLoginSession. The session is created on
// first use, so the controller's init does not change.

@implementation TGLoginViewController (Session)

- (TGLoginSession *)loginSession {
	if (_loginSession == nil)
		_loginSession = [[TGLoginSession alloc] init];
	return _loginSession;
}

- (void)adoptLoginSession:(TGLoginSession *)session {
	_loginSession = session;
}

- (TGLoginStep)currentStep {
	return [self loginSession].currentStep;
}

- (void)setCurrentStep:(TGLoginStep)currentStep {
	[self loginSession].currentStep = currentStep;
}

- (NSString *)savedPhoneNumber {
	return [self loginSession].savedPhoneNumber;
}

- (void)setSavedPhoneNumber:(NSString *)savedPhoneNumber {
	[self loginSession].savedPhoneNumber = savedPhoneNumber;
}

- (NSString *)emailPattern {
	return [self loginSession].emailPattern;
}

- (void)setEmailPattern:(NSString *)emailPattern {
	[self loginSession].emailPattern = emailPattern;
}

- (NSString *)passwordHint {
	return [self loginSession].passwordHint;
}

- (void)setPasswordHint:(NSString *)passwordHint {
	[self loginSession].passwordHint = passwordHint;
}

- (NSString *)recoveryEmailPattern {
	return [self loginSession].recoveryEmailPattern;
}

- (void)setRecoveryEmailPattern:(NSString *)recoveryEmailPattern {
	[self loginSession].recoveryEmailPattern = recoveryEmailPattern;
}

- (NSString *)verifiedRecoveryCode {
	return [self loginSession].verifiedRecoveryCode;
}

- (void)setVerifiedRecoveryCode:(NSString *)verifiedRecoveryCode {
	[self loginSession].verifiedRecoveryCode = verifiedRecoveryCode;
}

- (NSString *)pendingNewPassword {
	return [self loginSession].pendingNewPassword;
}

- (void)setPendingNewPassword:(NSString *)pendingNewPassword {
	[self loginSession].pendingNewPassword = pendingNewPassword;
}

- (NSString *)nextCodeTypeTitle {
	return [self loginSession].nextCodeTypeTitle;
}

- (void)setNextCodeTypeTitle:(NSString *)nextCodeTypeTitle {
	[self loginSession].nextCodeTypeTitle = nextCodeTypeTitle;
}

- (BOOL)codeIsText {
	return [self loginSession].codeIsText;
}

- (void)setCodeIsText:(BOOL)codeIsText {
	[self loginSession].codeIsText = codeIsText;
}

- (BOOL)codeIsPhrase {
	return [self loginSession].codeIsPhrase;
}

- (void)setCodeIsPhrase:(BOOL)codeIsPhrase {
	[self loginSession].codeIsPhrase = codeIsPhrase;
}

- (NSInteger)expectedCodeLength {
	return [self loginSession].expectedCodeLength;
}

- (void)setExpectedCodeLength:(NSInteger)expectedCodeLength {
	[self loginSession].expectedCodeLength = expectedCodeLength;
}

- (NSInteger)resendSeconds {
	return [self loginSession].resendSeconds;
}

- (void)setResendSeconds:(NSInteger)resendSeconds {
	[self loginSession].resendSeconds = resendSeconds;
}

- (NSInteger)callRequestState {
	return [self loginSession].callRequestState;
}

- (void)setCallRequestState:(NSInteger)callRequestState {
	[self loginSession].callRequestState = callRequestState;
}

- (BOOL)suppressResendButton {
	return [self loginSession].suppressResendButton;
}

- (void)setSuppressResendButton:(BOOL)suppressResendButton {
	[self loginSession].suppressResendButton = suppressResendButton;
}

- (NSString *)termsText {
	return [self loginSession].termsText;
}

- (void)setTermsText:(NSString *)termsText {
	[self loginSession].termsText = termsText;
}

- (NSInteger)termsMinUserAge {
	return [self loginSession].termsMinUserAge;
}

- (void)setTermsMinUserAge:(NSInteger)termsMinUserAge {
	[self loginSession].termsMinUserAge = termsMinUserAge;
}

- (NSString *)lastQueriedPhonePrefix {
	return [self loginSession].lastQueriedPhonePrefix;
}

- (void)setLastQueriedPhonePrefix:(NSString *)lastQueriedPhonePrefix {
	[self loginSession].lastQueriedPhonePrefix = lastQueriedPhonePrefix;
}

- (BOOL)countryCodeEdited {
	return [self loginSession].countryCodeEdited;
}

- (void)setCountryCodeEdited:(BOOL)countryCodeEdited {
	[self loginSession].countryCodeEdited = countryCodeEdited;
}

- (BOOL)didPrefillGuessedCountry {
	return [self loginSession].didPrefillGuessedCountry;
}

- (void)setDidPrefillGuessedCountry:(BOOL)didPrefillGuessedCountry {
	[self loginSession].didPrefillGuessedCountry = didPrefillGuessedCountry;
}

@end
