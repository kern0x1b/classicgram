#import "TGLoginViewController.h"
#import "TGClient.h"
#import "TGClient+TDSenders.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTheme.h"
#import "TGCountryPickerViewController.h"
#import "TGPhoneFormat.h"
#import "TGLoginService.h"
#import "TDLib.h"
#import "TGActionSheet.h"
#import "TGQRImage.h"
#import "TGAccountManager.h"
#import "TGBackspaceTextField.h"
#import "TGLoginToolbarButton.h"
#import <QuartzCore/QuartzCore.h>
#import "TGLoginViewControllerInternal.h"
#import "TGAlertView.h"

@implementation TGLoginViewController (Submission)

#pragma mark - submission

- (void)submitPhoneNumber:(NSString *)text {
	NSString *code = [self digitsOnly:self.countryCodeField.text];
	NSString *fullPhone = [NSString stringWithFormat:@"+%@%@", code, [self digitsOnly:text]];

	NSInteger existing = [self slotAlreadyHoldingPhoneDigits:[self digitsOnly:fullPhone]];
	if (existing >= 0) {
		[self setBusy:NO];
		self.slotToSwitchTo = existing;
		TGAlertView *alert = [[TGAlertView alloc]
				initWithTitle:nil
					  message:TGStr_Login_PhoneNumberAlreadyAuthorized()
					 delegate:self
			cancelButtonTitle:TGStr_Common_OK()
			otherButtonTitles:TGStr_Login_PhoneNumberAlreadyAuthorizedSwitch(), nil];
		alert.tag = kLoginExistingAccountAlertTag;
		[alert show];
		return;
	}

	self.savedPhoneNumber = fullPhone;
	__weak TGLoginViewController *weakSelf = self;
	[TGLoginService startLoginWithPhoneNumber:fullPhone
							  isCurrentNumber:NO
								   completion:^(TDError *error, NSInteger retryAfterSeconds) {
									   TGLoginViewController *strongSelf = weakSelf;
									   if (strongSelf == nil || !error)
										   return;
									   if (strongSelf.currentStep != TGLoginStepPhone)
										   return;
									   [strongSelf setBusy:NO];
									   [strongSelf shakeInputRow];
									   [strongSelf showLoginAlert:[strongSelf loginErrorMessage:TGStr_Login_UnknownError()
										   forRetryAfterSeconds:retryAfterSeconds]];
									   [strongSelf.inputField becomeFirstResponder];
								   }];
}

- (void)submitCode:(NSString *)text {
	NSString *code = self.codeIsText ? text : [self digitsOnly:text];
	__weak TGLoginViewController *weakSelf = self;
	[TGLoginService sendCode:code completion:^(TDError *error, NSInteger retryAfterSeconds) {
		TGLoginViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		[strongSelf setBusy:NO];
		if (error) {
			strongSelf.inputField.text = @"";
			[strongSelf updateNextEnabled];
			[strongSelf showLoginAlert:[strongSelf loginErrorMessage:TGStr_Login_WrongCodeError()
											 forRetryAfterSeconds:retryAfterSeconds]];
		}
	}];
}

- (void)submitRegistrationFirstName:(NSString *)text {
	NSString *lastName = [self.lastNameField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	__weak TGLoginViewController *weakSelf = self;
	[[TGClient shared] tdRegisterUserWithFirstName:(text ?: @"") lastName:((lastName.length > 0 ? lastName : nil) ?: @"") disableNotification:NO completion:^(__unused TDOk *ok, TDError *error) {
		TGLoginViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		[strongSelf setBusy:NO];
		if (error)
			[strongSelf showLoginAlert:TGStr_Login_UnknownError()];
	}];
}

- (void)submitPassword:(NSString *)text {
	__weak TGLoginViewController *weakSelf = self;
	[TGLoginService sendPassword:text completion:^(TDError *error, NSInteger retryAfterSeconds) {
		TGLoginViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		[strongSelf setBusy:NO];
		if (error) {
			strongSelf.inputField.text = @"";
			[strongSelf updateNextEnabled];
			[strongSelf showLoginAlert:[strongSelf loginErrorMessage:TGStr_TwoStepAuth_ThatPasswordIsWrong()
											 forRetryAfterSeconds:retryAfterSeconds]];
		}
	}];
}

- (void)submitEmailAddress:(NSString *)text {
	__weak TGLoginViewController *weakSelf = self;
	[TGLoginService setAuthenticationEmailAddress:text completion:^(TDAuthorizationStateWaitEmailCode *state, TDError *error) {
		TGLoginViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		[strongSelf setBusy:NO];
		NSString *pattern = error ? nil : state.codeInfo.emailAddressPattern;
		if (pattern.length == 0) {
			[strongSelf showLoginAlert:TGStr_Login_EmailAddressNotAcceptedMessage()];
			return;
		}
		[strongSelf showEmailCodeStepWithPattern:pattern];
	}];
}

- (void)submitEmailCode:(NSString *)text {
	__weak TGLoginViewController *weakSelf = self;
	[TGLoginService checkAuthenticationEmailCode:text completion:^(TDError *error) {
		TGLoginViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		[strongSelf setBusy:NO];
		if (error) {
			strongSelf.inputField.text = @"";
			[strongSelf updateNextEnabled];
			[strongSelf showLoginAlert:TGStr_Login_InvalidCodeError()];
		}
	}];
}

- (void)submitRecoveryCode:(NSString *)text {
	__weak TGLoginViewController *weakSelf = self;
	[[TGClient shared] tdCheckAuthenticationPasswordRecoveryCodeWithRecoveryCode:(text ?: @"") completion:^(__unused TDOk *ok, TDError *error) {
		TGLoginViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		[strongSelf setBusy:NO];
		if (error) {
			strongSelf.inputField.text = @"";
			[strongSelf updateNextEnabled];
			[strongSelf showLoginAlert:TGStr_Login_InvalidCodeError()];
			return;
		}
		strongSelf.verifiedRecoveryCode = text;
		[strongSelf showNewPasswordStep];
	}];
}

- (void)submitNewPassword:(NSString *)text {
	self.pendingNewPassword = text;
	[self showNewPasswordConfirmStep];
}

- (void)submitNewPasswordConfirm:(NSString *)text {
	if (![text isEqualToString:self.pendingNewPassword]) {
		[self setBusy:NO];
		self.inputField.text = @"";
		[self updateNextEnabled];
		[self shakeInputRow];
		[self showLoginAlert:TGStr_TwoStepAuth_SetupPasswordConfirmFailed()];
		return;
	}
	[self showNewPasswordHintStep];
}

- (void)submitNewPasswordHint:(NSString *)text {
	if (text.length > 0 && [text isEqualToString:self.pendingNewPassword]) {
		[self setBusy:NO];
		self.inputField.text = @"";
		[self updateNextEnabled];
		[self shakeInputRow];
		[self showLoginAlert:TGStr_TwoStepAuth_TheHintCannotBeThePasswordItself()];
		return;
	}
	[self finishNewPasswordRecoveryWithHint:text.length > 0 ? text : nil];
}

- (void)finishNewPasswordRecoveryWithHint:(NSString *)hint {
	__weak TGLoginViewController *weakSelf = self;
	NSString *password = self.pendingNewPassword;
	[[TGClient shared] tdRecoverAuthenticationPasswordWithRecoveryCode:(self.verifiedRecoveryCode ?: @"") tdNewPassword:(password ?: @"") tdNewHint:(hint ?: @"") completion:^(__unused TDOk *ok, TDError *error) {
		TGLoginViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		[strongSelf setBusy:NO];
		if (error) {
			[strongSelf showLoginAlert:TGStr_Login_UnknownError()];
			return;
		}
		strongSelf.pendingNewPassword = nil;
		strongSelf.verifiedRecoveryCode = nil;
	}];
}

- (NSString *)loginErrorMessage:(NSString *)genericMessage forRetryAfterSeconds:(NSInteger)retryAfterSeconds {
	if (retryAfterSeconds < 0)
		return genericMessage;
	return TGStr_Login_FloodWait(retryAfterSeconds);
}

- (void)showLoginAlert:(NSString *)message {
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:@""
						 message:message
						delegate:nil
			   cancelButtonTitle:TGStr_Common_OK()
			   otherButtonTitles:nil];
	[alert show];
}

@end
