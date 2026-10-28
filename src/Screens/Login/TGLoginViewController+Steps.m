#import "TGLoginViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTheme.h"
#import "TGCountryPickerViewController.h"
#import "TGPhoneFormat.h"
#import "TGLoginService.h"
#import "TGFlattenAccount.h"
#import "TDAuthenticationCodeInfo.h"
#import "TDAuthenticationCodeType.h"
#import "TDAuthorizationStateWaitEmailCode.h"
#import "TDEmailAddressAuthenticationCodeInfo.h"
#import "TDEmailAddressResetState.h"
#import "TDEmailAddressResetStatePending.h"
#import "TDError.h"
#import "TDTermsOfService.h"
#import "TDFormattedText.h"
#import "TGActionSheet.h"
#import "TGAccountManager.h"
#import "TGBackspaceTextField.h"
#import "TGLoginToolbarButton.h"
#import <QuartzCore/QuartzCore.h>
#import "TGLoginViewControllerInternal.h"

@implementation TGLoginViewController (Steps)

#pragma mark - steps

- (void)enterStep:(TGLoginStep)step title:(NSString *)title notice:(NSString *)notice {
	self.currentStep = step;
	self.title = title;
	self.noticeLabel.text = notice;
}

- (void)finishStepTransition {
	[self layoutInterface];
	[self updateNextEnabled];
}

- (void)finishStepTransitionFocusingInput {
	[self finishStepTransition];
	[self.inputField becomeFirstResponder];
}

- (void)showCodeStepWithPhoneNumber:(NSString *)phoneNumber {
	(void)self.view;
	[self setBusy:NO];
	self.suppressResendButton = NO;
	self.codeIsText = NO;
	self.codeIsPhrase = NO;
	self.expectedCodeLength = 5;
	[self enterStep:TGLoginStepCode
			  title:phoneNumber.length > 0 ? phoneNumber : (self.savedPhoneNumber.length > 0 ? self.savedPhoneNumber : TGStr_Login_EnterCodeSMSTitle())
			 notice:TGStr_Login_EnterCodeSMSText(phoneNumber.length > 0 ? phoneNumber : self.savedPhoneNumber)];

	self.inputField.text = @"";
	self.inputField.secureTextEntry = NO;
	self.inputField.placeholder = TGStr_Login_Code();
	self.inputField.keyboardType = UIKeyboardTypeNumberPad;
	self.inputField.autocapitalizationType = UITextAutocapitalizationTypeNone;

	[self setLoginButton:self.resendButton title:TGStr_Login_SendCodeViaSms()];
	[self setLoginButton:self.extraButton title:TGStr_Login_HaveNotReceivedCodeInternal()];
	self.nextCodeTypeTitle = nil;
	self.nextCodeType = nil;

	[self installBackButton];
	[self startResendCountdown];
	[self finishStepTransitionFocusingInput];

	__weak TGLoginViewController *weakSelf = self;
	[TGLoginService authenticationCodeInfoWithCompletion:^(TDAuthenticationCodeInfo *info, TDError *error) {
		TGLoginViewController *strongSelf = weakSelf;
		if (strongSelf == nil || strongSelf.currentStep != TGLoginStepCode || error)
			return;
		[strongSelf applyCodeInfo:info];
	}];
}

- (void)applyTextCodeType:(BOOL)isPhrase {
	self.codeIsText = YES;
	self.codeIsPhrase = isPhrase;

	self.inputField.keyboardType = UIKeyboardTypeDefault;
	self.inputField.autocorrectionType = UITextAutocorrectionTypeNo;
	self.inputField.autocapitalizationType = UITextAutocapitalizationTypeNone;
	self.inputField.placeholder = isPhrase ? TGStr_Login_EnterPhrasePlaceholder() : TGStr_Login_EnterWordPlaceholder();
	if ([self.inputField isFirstResponder])
		[self.inputField reloadInputViews];

	self.noticeLabel.text = isPhrase ? TGStr_Login_EnterPhraseText(self.savedPhoneNumber ?: @"") : TGStr_Login_EnterWordText(self.savedPhoneNumber ?: @"");
}

- (void)applyCodeInfo:(TDAuthenticationCodeInfo *)info {
	TDAuthenticationCodeType *type = info.type;
	BOOL isWordCode = type.kind == TDAuthenticationCodeTypeKindAuthenticationCodeTypeSmsWord;
	BOOL isPhraseCode = type.kind == TDAuthenticationCodeTypeKindAuthenticationCodeTypeSmsPhrase;

	if (isWordCode || isPhraseCode) {
		[self applyTextCodeType:isPhraseCode];
	} else if (self.codeIsText) {
		self.codeIsText = NO;
		self.codeIsPhrase = NO;
		self.inputField.placeholder = TGStr_Login_Code();
		self.inputField.keyboardType = UIKeyboardTypeNumberPad;
		if ([self.inputField isFirstResponder])
			[self.inputField reloadInputViews];
	}

	NSInteger reportedLength = TGAccountCodeLength(type);
	self.expectedCodeLength = reportedLength > 0 ? reportedLength : 5;

	NSString *description = TGAccountCodeDescription(type, info.phoneNumber);
	if (!self.codeIsText && description.length > 0)
		self.noticeLabel.text = description;

	self.nextCodeType = info.nextType;

	NSString *nextDescription = TGAccountNextTitle(info.nextType);
	if (nextDescription.length > 0) {
		self.nextCodeTypeTitle = nextDescription;
		[self setLoginButton:self.resendButton title:nextDescription];
	}

	if (info.timeout > 0) {
		[self stopResendCountdown];
		self.resendSeconds = info.timeout;
		self.callRequestState = 0;
		self.timeoutLabel.alpha = 1.0f;
		[self startResendTimer];
	}

	[self updateResendTitle];
	[self layoutInterface];
}

- (void)showRegistrationStep {
	(void)self.view;
	[self setBusy:NO];
	[self stopResendCountdown];
	[self enterStep:TGLoginStepRegistration
			  title:TGStr_Login_InfoTitle()
			 notice:TGStr_Login_InfoHelp()];

	self.inputField.text = @"";
	self.inputField.secureTextEntry = NO;
	self.inputField.font = [UIFont boldSystemFontOfSize:15.0f];
	self.inputField.placeholder = TGStr_Login_InfoFirstNamePlaceholder();
	self.inputField.keyboardType = UIKeyboardTypeDefault;
	self.inputField.autocapitalizationType = UITextAutocapitalizationTypeWords;
	self.inputField.returnKeyType = UIReturnKeyNext;
	self.lastNameField.text = @"";

	[self installBackButton];
	[self finishStepTransitionFocusingInput];

	__weak TGLoginViewController *weakSelf = self;
	[TGLoginService registrationTermsWithCompletion:^(TDTermsOfService *terms, TDError *error) {
		TGLoginViewController *strongSelf = weakSelf;
		if (strongSelf == nil || strongSelf.currentStep != TGLoginStepRegistration || error)
			return;
		[strongSelf applyRegistrationTerms:terms];
	}];
}

- (void)applyRegistrationTerms:(TDTermsOfService *)terms {
	NSString *text = terms.text.text ?: @"";
	self.termsText = text;

	self.termsMinUserAge = terms.minUserAge;

	if (!terms.showPopup)
		return;

	NSMutableString *message = [NSMutableString string];
	if (text.length > 0)
		[message appendString:text];
	if (self.termsMinUserAge > 0) {
		if (message.length > 0)
			[message appendString:@"\n\n"];
		[message appendString:TGStr_Login_TermsOfServiceMinAgeFormat((int)self.termsMinUserAge)];
	}
	if (message.length == 0)
		return;

	[self.inputField resignFirstResponder];
	UIAlertView *alert = [UIAlertView alloc];
	alert = [alert initWithTitle:TGStr_Login_TermsOfServiceHeader()
						 message:message
						delegate:self
			   cancelButtonTitle:TGStr_Call_Decline()
			   otherButtonTitles:TGStr_Call_Accept(), nil];
	alert.tag = kLoginAlertTerms;
	[alert show];
}

- (void)lastNameBackgroundTapped {
	[self.lastNameField becomeFirstResponder];
}

- (void)showPasswordStepWithHint:(NSString *)hint recoveryEmailPattern:(NSString *)recoveryEmailPattern {
	(void)self.view;
	[self setBusy:NO];
	self.passwordHint = hint;
	self.recoveryEmailPattern = recoveryEmailPattern;
	NSString *notice = TGStr_LoginPassword_PasswordHelp();
	if (hint.length > 0)
		notice = [notice stringByAppendingFormat:@"\n\n%@ %@", TGStr_LoginPassword_PasswordHint(), hint];
	[self enterStep:TGLoginStepPassword
			  title:TGStr_TwoStepAuth_EnterPasswordTitle()
			 notice:notice];
	[self setLoginButton:self.extraButton title:TGStr_LoginPassword_ForgotPassword()];

	self.inputField.text = @"";
	self.inputField.placeholder = TGStr_LoginPassword_PasswordPlaceholder();
	self.inputField.secureTextEntry = YES;
	self.inputField.keyboardType = UIKeyboardTypeDefault;
	self.inputField.returnKeyType = UIReturnKeyDone;
	self.inputField.autocapitalizationType = UITextAutocapitalizationTypeNone;

	[self stopResendCountdown];
	[self installBackButton];
	[self finishStepTransitionFocusingInput];
}

- (void)showPhoneStep {
	(void)self.view;
	[self setBusy:NO];
	[self enterStep:TGLoginStepPhone
			  title:TGStr_Login_PhoneTitle()
			 notice:TGStr_Login_PhoneAndCountryHelp()];

	self.inputField.text = @"";
	self.inputField.secureTextEntry = NO;
	self.inputField.font = [UIFont boldSystemFontOfSize:18];
	self.inputField.placeholder = TGStr_Login_PhonePlaceholder();
	self.inputField.keyboardType = UIKeyboardTypeNumberPad;
	self.inputField.returnKeyType = UIReturnKeyDone;
	self.inputField.autocapitalizationType = UITextAutocapitalizationTypeNone;
	self.codeIsText = NO;
	self.codeIsPhrase = NO;
	self.lastQueriedPhonePrefix = nil;

	[self stopResendCountdown];
	[self installCancelButtonIfNeeded];
	[self finishStepTransitionFocusingInput];
	[self prefillGuessedCountry];
}

- (BOOL)handleExistingAccountAlert:(UIAlertView *)alertView buttonIndex:(NSInteger)buttonIndex {
	if (alertView.tag != kLoginExistingAccountAlertTag)
		return NO;
	NSInteger slot = self.slotToSwitchTo;
	self.slotToSwitchTo = -1;
	if (buttonIndex != alertView.cancelButtonIndex && slot >= 0)
		dispatch_async(dispatch_get_main_queue(), ^{
			[[TGAccountManager shared] switchToSlotAbandoningAdd:slot];
		});
	return YES;
}

- (void)showEmailStep {
	(void)self.view;
	[self setBusy:NO];
	[self stopResendCountdown];
	[self enterStep:TGLoginStepEmail
			  title:TGStr_CheckoutInfo_ReceiverInfoEmail()
			 notice:TGStr_Login_AddEmailText()];

	self.inputField.text = @"";
	self.inputField.secureTextEntry = NO;
	self.inputField.placeholder = TGStr_CheckoutInfo_ReceiverInfoEmail();
	self.inputField.keyboardType = UIKeyboardTypeEmailAddress;

	[self installBackButton];
	[self finishStepTransitionFocusingInput];
}

- (void)showEmailCodeStepWithPattern:(NSString *)pattern {
	(void)self.view;
	[self setBusy:NO];
	self.suppressResendButton = NO;
	self.emailPattern = pattern;
	[self enterStep:TGLoginStepEmailCode
			  title:TGStr_Login_EnterCodeEmailTitle()
			 notice:TGStr_Login_EnterCodeEmailText(pattern)];

	self.inputField.text = @"";
	self.inputField.secureTextEntry = NO;
	self.inputField.placeholder = TGStr_Login_Code();
	self.inputField.keyboardType = UIKeyboardTypeNumberPad;

	[self setLoginButton:self.resendButton title:TGStr_Login_Email_ResetTitle()];
	[self installBackButton];
	[self finishStepTransitionFocusingInput];

	__weak TGLoginViewController *weakSelf = self;
	[TGLoginService authenticationEmailStateWithCompletion:^(TDAuthorizationStateWaitEmailCode *state, TDError *error) {
		TGLoginViewController *strongSelf = weakSelf;
		if (strongSelf == nil || strongSelf.currentStep != TGLoginStepEmailCode || error)
			return;
		[strongSelf applyEmailState:state];
	}];
}

- (void)applyEmailState:(TDAuthorizationStateWaitEmailCode *)state {
	TDEmailAddressResetState *resetState = state.emailAddressResetState;

	if (resetState.kind == TDEmailAddressResetStateKindEmailAddressResetStatePending) {
		[self stopResendCountdown];
		self.resendSeconds = ((TDEmailAddressResetStatePending *)resetState).resetIn;
		if (self.resendSeconds > 0)
			[self startResendTimer];
	} else if (resetState.kind == TDEmailAddressResetStateKindEmailAddressResetStateAvailable) {
		[self stopResendCountdown];
	} else {
		[self stopResendCountdown];
		self.suppressResendButton = YES;
	}

	[self updateResendTitle];
	[self layoutInterface];
}

- (void)showRecoveryCodeStep {
	(void)self.view;
	[self setBusy:NO];
	[self stopResendCountdown];
	NSString *notice = self.recoveryEmailPattern.length > 0
		? TGStr_Login_RecoveryCodeNoticeWithEmail(self.recoveryEmailPattern)
		: TGStr_Login_RecoveryCodeNotice();
	[self enterStep:TGLoginStepRecoveryCode
			  title:TGStr_TwoStepAuth_RecoveryTitle()
			 notice:notice];

	self.inputField.text = @"";
	self.inputField.secureTextEntry = NO;
	self.inputField.placeholder = TGStr_Login_Code();
	self.inputField.keyboardType = UIKeyboardTypeNumberPad;

	[self installBackButton];
	[self finishStepTransitionFocusingInput];
}

- (void)showNewPasswordStep {
	(void)self.view;
	[self setBusy:NO];
	[self stopResendCountdown];
	[self enterStep:TGLoginStepNewPassword
			  title:TGStr_TwoFactorSetup_PasswordRecovery_Title()
			 notice:TGStr_TwoFactorSetup_PasswordRecovery_Text()];

	self.inputField.text = @"";
	self.inputField.secureTextEntry = YES;
	self.inputField.placeholder = TGStr_TwoFactorSetup_PasswordRecovery_PlaceholderPassword();
	self.inputField.keyboardType = UIKeyboardTypeDefault;

	[self installBackButton];
	[self finishStepTransitionFocusingInput];
}

- (void)showNewPasswordConfirmStep {
	(void)self.view;
	[self setBusy:NO];
	[self stopResendCountdown];
	[self enterStep:TGLoginStepNewPasswordConfirm
			  title:TGStr_TwoFactorSetup_Password_PlaceholderConfirmPassword()
			 notice:TGStr_TwoStepAuth_SetupPasswordConfirmPassword()];

	self.inputField.text = @"";
	self.inputField.secureTextEntry = YES;
	self.inputField.placeholder = TGStr_LoginPassword_PasswordPlaceholder();
	self.inputField.keyboardType = UIKeyboardTypeDefault;

	[self installBackButton];
	[self finishStepTransitionFocusingInput];
}

- (void)showNewPasswordHintStep {
	(void)self.view;
	[self setBusy:NO];
	[self stopResendCountdown];
	[self enterStep:TGLoginStepNewPasswordHint
			  title:TGStr_TwoStepAuth_HintPlaceholder()
			 notice:TGStr_TwoStepAuth_AddHintDescription()];

	self.inputField.text = @"";
	self.inputField.secureTextEntry = NO;
	self.inputField.placeholder = TGStr_TwoStepAuth_HintPlaceholder();
	self.inputField.keyboardType = UIKeyboardTypeDefault;

	[self setLoginButton:self.extraButton title:TGStr_TwoStepAuth_SkipThisStep()];
	[self installBackButton];
	[self finishStepTransitionFocusingInput];
}

- (void)extraTapped {
	if (self.busy)
		return;

	__weak TGLoginViewController *weakSelf = self;

	if (self.currentStep == TGLoginStepCode) {
		[TGLoginService reportAuthenticationCodeMissing:nil completion:^(TDError *error) {
			TGLoginViewController *strongSelf = weakSelf;
			if (strongSelf == nil)
				return;
			[strongSelf showLoginAlert:error ? TGStr_Login_CodeMissingReportFailedMessage()
								  : TGStr_Login_CodeMissingReportedMessage()];
		}];
		return;
	}

	if (self.currentStep == TGLoginStepPassword) {
		[self setBusy:YES];
		[TGLoginService requestAuthenticationPasswordRecoveryWithCompletion:^(TDError *error) {
			TGLoginViewController *strongSelf = weakSelf;
			if (strongSelf == nil)
				return;
			[strongSelf setBusy:NO];
			if (error) {
				[strongSelf showPasswordResetOptions];
				return;
			}
			[strongSelf showRecoveryCodeStep];
		}];
		return;
	}

	if (self.currentStep == TGLoginStepNewPasswordHint) {
		[self setBusy:YES];
		[self finishNewPasswordRecoveryWithHint:nil];
	}
}

- (void)showPasswordResetOptions {
	[self.inputField resignFirstResponder];

	NSArray *actions = @[ [[TGActionSheetAction alloc] initWithTitle:TGStr_DeleteAccount_ConfirmationAlertDelete() action:@"delete" type:TGActionSheetActionTypeDestructive],
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:@"cancel" type:TGActionSheetActionTypeCancel] ];

	__weak TGLoginViewController *weakSelf = self;
	TGActionSheet *sheet = [TGActionSheet alloc];
	sheet = [sheet initWithTitle:TGStr_LoginPassword_NoRecoveryEmailOptions()
						 actions:actions
					 actionBlock:^(__unused id target, NSString *action) {
						 TGLoginViewController *strongSelf = weakSelf;
						 if (strongSelf == nil)
							 return;
						 if ([action isEqualToString:@"delete"])
							 [strongSelf confirmAccountDeletion];
						 else
							 [strongSelf.inputField becomeFirstResponder];
					 }
						  target:self];
	self.currentActionSheet = sheet;
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1) inView:self.view];
}

- (void)confirmAccountDeletion {
	UIAlertView *alert = [UIAlertView alloc];
	alert = [alert initWithTitle:TGStr_DeleteAccount_ConfirmationAlertDelete()
						 message:TGStr_DeleteAccount_ConfirmationAlertText()
						delegate:self
			   cancelButtonTitle:TGStr_Common_Cancel()
			   otherButtonTitles:TGStr_Common_Delete(), nil];
	alert.tag = kLoginAlertDeleteAccount;
	[alert show];
}

- (void)deleteAccountNow {
	[self setBusy:YES];
	__weak TGLoginViewController *weakSelf = self;
	[TGLoginService deleteAccountWithReason:@"Forgot password" password:nil completion:^(TDError *error) {
		TGLoginViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		[strongSelf setBusy:NO];
		if (!error)
			[strongSelf showPhoneStep];
		else
			[strongSelf showLoginAlert:TGStr_DeleteAccount_CouldNotBeDeletedMessage()];
	}];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
	if ([self handleExistingAccountAlert:alertView buttonIndex:buttonIndex])
		return;

	if (alertView.tag == kLoginAlertTerms) {
		if (buttonIndex == alertView.cancelButtonIndex) {
			[self logOutAndReturnToPhoneStep];
			return;
		}
		if (self.currentStep == TGLoginStepRegistration)
			[self.inputField becomeFirstResponder];
		return;
	}

	if (alertView.tag == kLoginAlertDeleteAccount) {
		if (buttonIndex != alertView.cancelButtonIndex)
			[self deleteAccountNow];
		else
			[self.inputField becomeFirstResponder];
	}
}

@end
