#import "TGPasswordCheckOutcome.h"
#import "TGAlertView.h"
#import "TGComplaintAlert.h"
#import "TGPrivacyViewController.h"
#import "TGDateUtils.h"
#import "TGStrings.h"
#import "TGClient+Privacy.h"
#import "TGClient+TDSenders.h"
#import "TGTableRow.h"
#import "TGTwoStepScreen.h"
#import "TGSecurityStepViewController.h"
#import "TGRecoveryEmailCodeConfirmation.h"
#import "TDLib.h"

@interface TGTwoStepViewController () <TGTwoStepScreenSource>
@property (nonatomic, strong) TDPasswordState *state;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL resettingPassword;
@end

@implementation TGTwoStepViewController

- (instancetype)init {
	__block __weak TGTwoStepViewController *source = nil;
	self = [super initWithBuilder:^{ return TGTwoStepScreenBuild(source); } style:TGTwoStepScreenStyle()];
	if (self)
		source = self;
	return self;
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[self reload];
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] passwordStateWithCompletion:^(TDPasswordState *state) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		if (state)
			strongSelf.state = state;
		[strongSelf refreshScreen];
	}];
}

- (BOOL)isLoading {
	return !self.loaded;
}

- (BOOL)isUnset {
	return self.loaded && ![self hasPassword];
}

- (BOOL)hasPassword {
	return self.state.hasPassword;
}

- (NSString *)hint {
	return self.state.passwordHint ?: @"";
}

- (NSString *)pendingEmailPattern {
	NSString *pattern = self.state.recoveryEmailAddressCodeInfo.emailAddressPattern;
	if (pattern.length)
		return pattern;
	return nil;
}

- (BOOL)hasRecoveryEmail {
	return self.state.hasRecoveryEmailAddress;
}

- (NSInteger)pendingResetDate {
	return self.state.pendingResetDate;
}

- (BOOL)resetPasswordReady {
	NSInteger pending = [self pendingResetDate];
	return pending > 0 && pending <= (NSInteger)[[NSDate date] timeIntervalSince1970];
}

- (BOOL)showsResetRow {
	if (![self hasPassword])
		return NO;
	return [self pendingResetDate] > 0 || ![self hasRecoveryEmail];
}

- (NSString *)describeDate:(NSInteger)date {
	return [TGDateUtils stringForFullDateAndTime:(int)date];
}

- (NSArray *)loadingRows {
	return @[];
}

- (NSArray *)setPasswordRows {
	__weak typeof(self) weakSelf = self;
	return @[ [TGTableRow linkRowWithIdentifier:@"set_password"
										  title:TGStr_TwoStepAuth_SetPassword()
										   tone:TGTableRowToneAccent
										 action:^{
											 [weakSelf startSetPassword];
										 }] ];
}

- (NSArray *)statusRows {
	NSMutableArray *rows = [NSMutableArray array];
	[rows addObject:[TGTableRow valueRowWithIdentifier:@"password"
												 title:TGStr_LoginPassword_PasswordPlaceholder()
												detail:TGStr_PrivacySettings_PasscodeOn()
											  copyable:NO]];
	if ([self hint].length)
		[rows addObject:[TGTableRow valueRowWithIdentifier:@"hint"
													 title:TGStr_TwoStepAuth_HintPlaceholder()
													detail:[self hint]
												  copyable:NO]];
	return rows;
}

- (NSArray *)changeRows {
	__weak typeof(self) weakSelf = self;
	NSString *emailTitle = [self pendingEmailPattern]
		? TGStr_TwoStepAuth_EnterEmailCode()
		: ([self hasRecoveryEmail] ? TGStr_TwoStepAuth_ChangeEmail() : TGStr_TwoStepAuth_SetupEmail());
	return @[
		[TGTableRow linkRowWithIdentifier:@"change_password"
									title:TGStr_TwoStepAuth_ChangePassword()
									 tone:TGTableRowToneAccent
								   action:^{
									   [weakSelf startChangePassword];
								   }],
		[TGTableRow linkRowWithIdentifier:@"recovery_email"
									title:emailTitle
									 tone:TGTableRowToneAccent
								   action:^{
									   [weakSelf recoveryEmailPressed];
								   }]
	];
}

- (NSArray *)removalRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	[rows addObject:[TGTableRow destructiveRowWithIdentifier:@"remove_password"
													   title:TGStr_TwoStepAuth_RemovePassword()
													 enabled:YES
													  action:^{
														  [weakSelf confirmDisablingPassword];
													  }]];
	if ([self showsResetRow]) {
		BOOL awaitingCancellableReset = [self pendingResetDate] > 0 && ![self resetPasswordReady];
		NSString *title = awaitingCancellableReset
			? TGStr_TwoStepAuth_CancelResetTitle()
			: TGStr_TwoStepAuth_RecoveryUnavailableResetTitle();
		[rows addObject:[TGTableRow linkRowWithIdentifier:@"reset_password"
													title:title
													 tone:awaitingCancellableReset ? TGTableRowToneAccent : TGTableRowToneDestructive
												   action:^{
													   [weakSelf resetRowPressed];
												   }]];
	}
	return rows;
}

- (NSString *)statusFooter {
	NSString *pending = [self pendingEmailPattern];
	if (pending)
		return TGStr_TwoStepAuth_PendingEmailCodeFooterFormat(pending);
	if (![self hasRecoveryEmail])
		return TGStr_TwoStepAuth_NoRecoveryEmailFooter();
	return nil;
}

- (NSString *)removalFooter {
	NSInteger pending = [self pendingResetDate];
	if (pending > 0)
		return TGStr_TwoStepAuth_PendingResetFooterFormat([self describeDate:pending]);
	if ([self showsResetRow])
		return TGStr_TwoStepAuth_RemovePasswordWithRecoveryFooter();
	return TGStr_TwoStepAuth_RemovePasswordFooter();
}

- (void)recoveryEmailPressed {
	NSString *pending = [self pendingEmailPattern];
	if (pending)
		[self askRecoveryCodeForPattern:pending replacingStep:nil];
	else
		[self startSetRecoveryEmail];
}

- (void)resetRowPressed {
	NSInteger pending = [self pendingResetDate];
	if (pending > 0 && ![self resetPasswordReady])
		[self confirmCancellingReset];
	else if (pending > 0)
		[self startPasswordReset];
	else
		[self confirmStartingPasswordReset];
}

- (TGSecurityStepViewController *)stepWithTitle:(NSString *)title
										caption:(NSString *)caption
									placeholder:(NSString *)placeholder
										 footer:(NSString *)footer {
	TGSecurityStepViewController *step = [[TGSecurityStepViewController alloc] init];
	step.stepTitle = title;
	step.stepCaption = caption;
	step.placeholder = placeholder;
	step.footerText = footer;
	return step;
}

- (void)popToSelfAnimated:(BOOL)animated {
	[self.navigationController popToViewController:self animated:animated];
	[self reload];
}

- (void)confirmWithTitle:(NSString *)title
				 message:(NSString *)message
			 cancelTitle:(NSString *)cancelTitle
				 okTitle:(NSString *)okTitle
				 perform:(void (^)(void))perform {
	TGAlertView *alert = [[TGAlertView alloc] initWithTitle:title
													message:message
										  cancelButtonTitle:cancelTitle
											  okButtonTitle:okTitle
											completionBlock:^(bool okButtonPressed) {
												if (okButtonPressed)
													perform();
											}];
	[alert show];
}

#pragma mark - setting a password

- (void)startSetPassword {
	__weak typeof(self) weakSelf = self;
	NSString *title = TGStr_LoginPassword_PasswordPlaceholder();
	NSString *caption = nil;
	NSString *placeholder = TGStr_LoginPassword_PasswordPlaceholder();
	NSString *footer = TGStr_TwoStepAuth_SetPasswordHelp();
	TGSecurityStepViewController *step = [self stepWithTitle:title caption:caption placeholder:placeholder footer:footer];
	step.onSubmit = ^(TGSecurityStepViewController *sender, NSString *text) {
		if (!text.length) {
			[sender refuseWithMessage:TGStr_TwoStepAuth_PleaseEnterAPassword()];
			return;
		}
		[weakSelf askReenterOfPassword:text oldPassword:nil];
	};
	[self.navigationController pushViewController:step animated:YES];
}

- (void)askReenterOfPassword:(NSString *)password oldPassword:(NSString *)oldPassword {
	__weak typeof(self) weakSelf = self;
	NSString *title = TGStr_TwoFactorSetup_Password_PlaceholderConfirmPassword();
	NSString *caption = nil;
	NSString *placeholder = TGStr_LoginPassword_PasswordPlaceholder();
	NSString *footer = TGStr_TwoStepAuth_SetupPasswordConfirmPassword();
	TGSecurityStepViewController *step = [self stepWithTitle:title caption:caption placeholder:placeholder footer:footer];
	step.onSubmit = ^(TGSecurityStepViewController *sender, NSString *text) {
		if (![text isEqualToString:password]) {
			[sender refuseWithMessage:TGStr_TwoStepAuth_SetupPasswordConfirmFailed()];
			return;
		}
		[weakSelf askHintForPassword:password oldPassword:oldPassword];
	};
	[self.navigationController pushViewController:step animated:YES];
}

- (void)askHintForPassword:(NSString *)password oldPassword:(NSString *)oldPassword {
	__weak typeof(self) weakSelf = self;
	NSString *title = TGStr_TwoStepAuth_HintPlaceholder();
	NSString *caption = nil;
	NSString *placeholder = TGStr_TwoStepAuth_HintPlaceholder();
	NSString *footer = TGStr_TwoStepAuth_AddHintDescription();
	TGSecurityStepViewController *step = [self stepWithTitle:title caption:caption placeholder:placeholder footer:footer];
	step.secure = NO;
	step.skipTitle = TGStr_TwoStepAuth_SkipThisStep();
	BOOL isChangingPassword = oldPassword.length > 0;
	step.onSubmit = ^(TGSecurityStepViewController *sender, NSString *text) {
		if ([text isEqualToString:password]) {
			[sender refuseWithMessage:TGStr_TwoStepAuth_TheHintCannotBeThePasswordItself()];
			return;
		}
		if (isChangingPassword) {
			[weakSelf commitPassword:password hint:text email:nil
						 oldPassword:oldPassword
							fromStep:sender];
			return;
		}
		[weakSelf askEmailForPassword:password hint:text oldPassword:oldPassword];
	};
	__weak TGSecurityStepViewController *weakStep = step;
	step.onSkip = ^{
		if (isChangingPassword) {
			[weakSelf commitPassword:password hint:nil email:nil
						 oldPassword:oldPassword
							fromStep:weakStep];
			return;
		}
		[weakSelf askEmailForPassword:password hint:nil oldPassword:oldPassword];
	};
	[self.navigationController pushViewController:step animated:YES];
}

- (void)askEmailForPassword:(NSString *)password hint:(NSString *)hint
				oldPassword:(NSString *)oldPassword {
	__weak typeof(self) weakSelf = self;
	NSString *title = TGStr_TwoStepAuth_EmailTitle();
	NSString *caption = nil;
	NSString *placeholder = TGStr_TwoStepAuth_Email();
	NSString *footer = TGStr_TwoStepAuth_EmailHelp();
	TGSecurityStepViewController *step = [self stepWithTitle:title caption:caption placeholder:placeholder footer:footer];
	step.secure = NO;
	step.email = YES;
	step.skipTitle = TGStr_TwoStepAuth_SkipThisStep();
	step.onSubmit = ^(TGSecurityStepViewController *sender, NSString *text) {
		if ([text rangeOfString:@"@"].location == NSNotFound || text.length < 5) {
			[sender refuseWithMessage:TGStr_TwoStepAuth_EmailInvalid()];
			return;
		}
		[weakSelf commitPassword:password hint:hint email:text
					 oldPassword:oldPassword
						fromStep:sender];
	};
	step.onSkip = ^{
		[weakSelf confirmSkippingRecoveryForPassword:password hint:hint
										 oldPassword:oldPassword];
	};
	[self.navigationController pushViewController:step animated:YES];
}

- (void)confirmSkippingRecoveryForPassword:(NSString *)password hint:(NSString *)hint
							   oldPassword:(NSString *)oldPassword {
	__weak typeof(self) weakSelf = self;
	[self confirmWithTitle:nil
				   message:TGStr_TwoStepAuth_EmailSkipAlert()
			   cancelTitle:TGStr_Common_Cancel()
				   okTitle:TGStr_Login_CancelPhoneVerificationContinue()
				   perform:^{
					   [weakSelf commitPassword:password hint:hint email:nil
								  oldPassword:oldPassword
									 fromStep:nil];
				   }];
}

- (void)commitPassword:(NSString *)password hint:(NSString *)hint email:(NSString *)email
		   oldPassword:(NSString *)oldPassword
			  fromStep:(TGSecurityStepViewController *)step {
	[step setBusy:YES];
	__weak typeof(self) weakSelf = self;
	TGClient *client = [TGClient shared];
	[client setPasswordWithOldPassword:oldPassword
						   newPassword:password
								  hint:hint
						 recoveryEmail:email
							completion:^(TDPasswordState *state) {
								__strong typeof(weakSelf) strongSelf = weakSelf;
								if (!strongSelf)
									return;
								if (!state) {
									if (step)
										[step refuseWithMessage:oldPassword.length
												? TGStr_TwoStepAuth_ThatPasswordIsWrong()
												: TGStr_TwoStepAuth_PasswordCouldNotBeSetMessage()];
									else
										TGPrivacyComplain(TGStr_TwoStepAuth_PasswordCouldNotBeSetMessage());
									return;
								}
								strongSelf.state = state;
								strongSelf.loaded = YES;
								NSString *pattern = state.recoveryEmailAddressCodeInfo.emailAddressPattern;
								if (pattern.length) {
									[strongSelf refreshScreen];
									[step setBusy:NO];
									[strongSelf askRecoveryCodeForPattern:pattern replacingStep:step];
									return;
								}
								[strongSelf popToSelfAnimated:YES];
							}];
}

- (void)askRecoveryCodeForPattern:(NSString *)pattern
					replacingStep:(TGSecurityStepViewController *)step {
	__weak typeof(self) weakSelf = self;
	NSString *title = TGStr_Login_Code();
	NSString *caption = TGStr_TwoStepAuth_ConfirmEmailDescription(pattern);
	NSString *placeholder = TGStr_Login_Code();
	NSString *footer = TGStr_TwoStepAuth_SwitchOnCodeFooterFormat(pattern);
	TGSecurityStepViewController *code = [self stepWithTitle:title caption:caption placeholder:placeholder footer:footer];
	code.secure = NO;
	code.numeric = YES;
	code.actionTitle = TGStr_Common_Done();
	code.skipTitle = TGStr_TwoStepAuth_ConfirmEmailResendCode();
	code.onSubmit = ^(TGSecurityStepViewController *sender, NSString *text) {
		if (!text.length) {
			[sender refuseWithMessage:TGStr_PrivacySettings_PleaseEnterTheCode()];
			return;
		}
		[sender setBusy:YES];
		[[TGClient shared] tdCheckRecoveryEmailAddressCodeWithCode:text ?: @"" completion:^(TDPasswordState *sentState, TDError *error) {
			TDPasswordState *state = error ? nil : sentState;
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (!TGRecoveryEmailCodeWasConfirmed(state)) {
				[sender refuseWithMessage:TGStr_TwoStepAuth_ThatCodeIsWrongOrHasExpired()];
				return;
			}
			strongSelf.state = state;
			[strongSelf popToSelfAnimated:YES];
		}];
	};
	__weak TGSecurityStepViewController *weakCode = code;
	code.onSkip = ^{
		__strong TGSecurityStepViewController *strongCode = weakCode;
		if (!strongCode)
			return;
		[strongCode setBusy:YES];
		[[TGClient shared] tdResendRecoveryEmailAddressCodeWithCompletion:^(TDPasswordState *sentState, TDError *error) {
			TDPasswordState *state = error ? nil : sentState;
			__strong TGSecurityStepViewController *innerCode = weakCode;
			if (innerCode)
				[innerCode setBusy:NO];
			TGPrivacyComplain(state ? TGStr_TwoStepAuth_CodeSentAgainMessage()
									: TGStr_TwoStepAuth_CodeNotSentAgainMessage());
		}];
	};
	code.onCancel = ^{
		__strong TGSecurityStepViewController *strongCode = weakCode;
		if (!strongCode)
			return;
		[strongCode setBusy:YES];
		[[TGClient shared] tdCancelRecoveryEmailAddressVerificationWithCompletion:^(TDPasswordState *sentState, TDError *error) {
			TDPasswordState *state = error ? nil : sentState;
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (!state) {
				__strong TGSecurityStepViewController *innerCode = weakCode;
				[innerCode refuseWithMessage:TGStr_TwoStepAuth_RecoveryEmailCancelFailedMessage()];
				return;
			}
			strongSelf.state = state;
			[strongSelf popToSelfAnimated:YES];
		}];
	};
	[self.navigationController pushViewController:code animated:YES];
}

#pragma mark - changing, disabling, recovery e-mail

- (void)startChangePassword {
	__weak typeof(self) weakSelf = self;
	NSString *title = TGStr_LoginPassword_PasswordPlaceholder();
	NSString *caption = TGStr_TwoStepAuth_EnterPasswordPassword();
	NSString *placeholder = TGStr_LoginPassword_PasswordPlaceholder();
	NSString *footer = [self hint].length
		? TGStr_TwoStepAuth_HintFooterFormat([self hint])
		: TGStr_TwoStepAuth_EnterCurrentPasswordFooter();
	TGSecurityStepViewController *step = [self stepWithTitle:title caption:caption placeholder:placeholder footer:footer];
	step.skipTitle = TGStr_TwoStepAuth_EnterPasswordForgot();
	step.onSubmit = ^(TGSecurityStepViewController *sender, NSString *text) {
		if (!text.length) {
			[sender refuseWithMessage:TGStr_TwoStepAuth_PleaseEnterYourPassword()];
			return;
		}
		[sender setBusy:YES];
		[[TGClient shared] recoveryEmailWithPassword:text completion:^(NSString *email, NSString *errorMessage) {
			if (!email) {
				[sender refuseWithMessage:TGPasswordCheckOutcomeForError(errorMessage, NO) == TGPasswordCheckOutcomeWrongPassword
						? TGStr_TwoStepAuth_ThatPasswordIsWrong()
						: TGStr_TwoStepAuth_PasswordNotChecked()];
				return;
			}
			[sender setBusy:NO];
			[weakSelf askNewPasswordWithOldPassword:text];
		}];
	};
	step.onSkip = ^{
		[weakSelf startPasswordRecovery];
	};
	[self.navigationController pushViewController:step animated:YES];
}

- (void)askNewPasswordWithOldPassword:(NSString *)oldPassword {
	__weak typeof(self) weakSelf = self;
	NSString *title = TGStr_TwoFactorSetup_PasswordRecovery_PlaceholderPassword();
	NSString *caption = nil;
	NSString *placeholder = TGStr_LoginPassword_PasswordPlaceholder();
	NSString *footer = TGStr_TwoStepAuth_SetupPasswordEnterPasswordChange();
	TGSecurityStepViewController *step = [self stepWithTitle:title caption:caption placeholder:placeholder footer:footer];
	step.onSubmit = ^(TGSecurityStepViewController *sender, NSString *text) {
		if (!text.length) {
			[sender refuseWithMessage:TGStr_TwoStepAuth_PleaseEnterAPassword()];
			return;
		}
		[weakSelf askReenterOfPassword:text oldPassword:oldPassword];
	};
	[self.navigationController pushViewController:step animated:YES];
}

- (void)startDisablePassword {
	__weak typeof(self) weakSelf = self;
	NSString *title = TGStr_LoginPassword_PasswordPlaceholder();
	NSString *caption = TGStr_TwoStepAuth_EnterPasswordPassword();
	NSString *placeholder = TGStr_LoginPassword_PasswordPlaceholder();
	NSString *footer = [self hint].length
		? TGStr_TwoStepAuth_HintFooterFormat([self hint])
		: TGStr_TwoStepAuth_ReEnterPasswordDescription();
	TGSecurityStepViewController *step = [self stepWithTitle:title caption:caption placeholder:placeholder footer:footer];
	step.actionTitle = TGStr_Common_Done();
	step.skipTitle = TGStr_TwoStepAuth_EnterPasswordForgot();
	step.onSkip = ^{
		[weakSelf startPasswordRecovery];
	};
	step.onSubmit = ^(TGSecurityStepViewController *sender, NSString *text) {
		if (!text.length) {
			[sender refuseWithMessage:TGStr_TwoStepAuth_PleaseEnterYourPassword()];
			return;
		}
		[sender setBusy:YES];
		[[TGClient shared] disablePasswordWithOldPassword:text completion:^(BOOL ok) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (!ok) {
				[sender refuseWithMessage:TGStr_TwoStepAuth_ThatPasswordIsWrong()];
				return;
			}
			[strongSelf popToSelfAnimated:YES];
		}];
	};
	[self.navigationController pushViewController:step animated:YES];
}

- (void)startSetRecoveryEmail {
	__weak typeof(self) weakSelf = self;
	NSString *title = TGStr_LoginPassword_PasswordPlaceholder();
	NSString *caption = TGStr_TwoStepAuth_EnterPasswordPassword();
	NSString *placeholder = TGStr_LoginPassword_PasswordPlaceholder();
	NSString *footer = TGStr_TwoStepAuth_ReEnterPasswordDescription();
	TGSecurityStepViewController *step = [self stepWithTitle:title caption:caption placeholder:placeholder footer:footer];
	step.onSubmit = ^(TGSecurityStepViewController *sender, NSString *text) {
		if (!text.length) {
			[sender refuseWithMessage:TGStr_TwoStepAuth_PleaseEnterYourPassword()];
			return;
		}
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[sender setBusy:YES];
		[[TGClient shared] recoveryEmailWithPassword:text completion:^(NSString *email, NSString *errorMessage) {
			__strong typeof(weakSelf) innerSelf = weakSelf;
			if (!innerSelf)
				return;
			if (!email) {
				[sender refuseWithMessage:TGPasswordCheckOutcomeForError(errorMessage, NO) == TGPasswordCheckOutcomeWrongPassword
						? TGStr_TwoStepAuth_ThatPasswordIsWrong()
						: TGStr_TwoStepAuth_PasswordNotChecked()];
				return;
			}
			[sender setBusy:NO];
			[innerSelf askRecoveryEmailWithPassword:text
										  current:email.length ? email : nil];
		}];
	};
	[self.navigationController pushViewController:step animated:YES];
}

- (void)askRecoveryEmailWithPassword:(NSString *)password current:(NSString *)current {
	__weak typeof(self) weakSelf = self;
	NSString *footer = current.length
		? TGStr_TwoStepAuth_RecoveryEmailCurrentFooterFormat(current)
		: TGStr_TwoStepAuth_RecoveryEmailSendsCodeFooter();
	NSString *title = TGStr_TwoStepAuth_EmailTitle();
	NSString *caption = TGStr_TwoStepAuth_EmailTitle();
	NSString *placeholder = TGStr_TwoStepAuth_Email();
	TGSecurityStepViewController *step = [self stepWithTitle:title caption:caption placeholder:placeholder footer:footer];
	step.secure = NO;
	step.email = YES;
	step.onSubmit = ^(TGSecurityStepViewController *sender, NSString *text) {
		if ([text rangeOfString:@"@"].location == NSNotFound || text.length < 5) {
			[sender refuseWithMessage:TGStr_TwoStepAuth_EmailInvalid()];
			return;
		}
		[sender setBusy:YES];
		[[TGClient shared] tdSetRecoveryEmailAddressWithPassword:password ?: @"" tdNewRecoveryEmailAddress:text ?: @"" completion:^(TDPasswordState *sentState, TDError *error) {
									 TDPasswordState *state = error ? nil : sentState;
									 __strong typeof(weakSelf) strongSelf = weakSelf;
									 if (!strongSelf)
										 return;
									 if (!state) {
										 [sender refuseWithMessage:TGStr_TwoStepAuth_TheAddressCouldNotBeSaved()];
										 return;
									 }
									 strongSelf.state = state;
									 NSString *pattern = state.recoveryEmailAddressCodeInfo.emailAddressPattern;
									 if (pattern.length) {
										 [strongSelf refreshScreen];
										 [sender setBusy:NO];
										 [strongSelf askRecoveryCodeForPattern:pattern replacingStep:sender];
										 return;
									 }
									 [strongSelf popToSelfAnimated:YES];
								 }];
	};
	[self.navigationController pushViewController:step animated:YES];
}

#pragma mark - forgotten password

- (void)startPasswordRecovery {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] requestPasswordRecoveryWithCompletion:
			^(NSString *emailPattern, NSInteger codeLength) {
				__strong typeof(weakSelf) strongSelf = weakSelf;
				if (!strongSelf)
					return;
				if (![emailPattern isKindOfClass:[NSString class]] || !emailPattern.length) {
					TGPrivacyComplain(TGStr_TwoStepAuth_RecoveryCodeCouldNotBeSentMessage());
					return;
				}
				[strongSelf askRecoveryCodeSentTo:emailPattern length:codeLength];
			}];
}

- (void)askRecoveryCodeSentTo:(NSString *)pattern length:(NSInteger)codeLength {
	__weak typeof(self) weakSelf = self;
	NSString *footer = TGStr_Login_EnterCodeEmailText(pattern);
	NSString *title = TGStr_Login_Code();
	NSString *caption = TGStr_TwoStepAuth_RecoveryCode();
	NSString *placeholder = TGStr_Login_Code();
	TGSecurityStepViewController *step = [self stepWithTitle:title caption:caption placeholder:placeholder footer:footer];
	step.secure = NO;
	step.numeric = YES;
	step.onSubmit = ^(TGSecurityStepViewController *sender, NSString *text) {
		if (!text.length) {
			[sender refuseWithMessage:TGStr_PrivacySettings_PleaseEnterTheCode()];
			return;
		}
		[sender setBusy:YES];
		[[TGClient shared] tdCheckPasswordRecoveryCodeWithRecoveryCode:text ?: @"" completion:^(TDOk *result, TDError *error) {
			BOOL ok = !error;
			[sender setBusy:NO];
			if (!ok) {
				[sender refuseWithMessage:TGStr_TwoStepAuth_ThatCodeIsWrongOrHasExpired()];
				return;
			}
			[weakSelf askRecoveredPasswordForCode:text];
		}];
	};
	[self.navigationController pushViewController:step animated:YES];
}

- (void)askRecoveredPasswordForCode:(NSString *)code {
	__weak typeof(self) weakSelf = self;
	NSString *title = TGStr_TwoFactorSetup_PasswordRecovery_PlaceholderPassword();
	NSString *caption = nil;
	NSString *placeholder = TGStr_LoginPassword_PasswordPlaceholder();
	NSString *footer = TGStr_TwoStepAuth_SetupPasswordEnterPasswordNew();
	TGSecurityStepViewController *step = [self stepWithTitle:title caption:caption placeholder:placeholder footer:footer];
	step.onSubmit = ^(TGSecurityStepViewController *sender, NSString *text) {
		if (!text.length) {
			[sender refuseWithMessage:TGStr_TwoStepAuth_PleaseEnterAPassword()];
			return;
		}
		[weakSelf askRecoveredPasswordAgain:text code:code];
	};
	[self.navigationController pushViewController:step animated:YES];
}

- (void)askRecoveredPasswordAgain:(NSString *)password code:(NSString *)code {
	__weak typeof(self) weakSelf = self;
	NSString *title = TGStr_TwoFactorSetup_PasswordRecovery_PlaceholderConfirmPassword();
	NSString *caption = nil;
	NSString *placeholder = TGStr_LoginPassword_PasswordPlaceholder();
	NSString *footer = nil;
	TGSecurityStepViewController *step = [self stepWithTitle:title caption:caption placeholder:placeholder footer:footer];
	step.onSubmit = ^(TGSecurityStepViewController *sender, NSString *text) {
		if (![text isEqualToString:password]) {
			[sender refuseWithMessage:TGStr_TwoStepAuth_SetupPasswordConfirmFailed()];
			return;
		}
		[weakSelf askRecoveredHintForPassword:password code:code];
	};
	[self.navigationController pushViewController:step animated:YES];
}

- (void)askRecoveredHintForPassword:(NSString *)password code:(NSString *)code {
	__weak typeof(self) weakSelf = self;
	NSString *title = TGStr_TwoStepAuth_HintPlaceholder();
	NSString *caption = nil;
	NSString *placeholder = TGStr_TwoStepAuth_HintPlaceholder();
	NSString *footer = TGStr_TwoStepAuth_AddHintDescription();
	TGSecurityStepViewController *step = [self stepWithTitle:title caption:caption placeholder:placeholder footer:footer];
	step.secure = NO;
	step.actionTitle = TGStr_Common_Done();
	step.skipTitle = TGStr_TwoStepAuth_SkipThisStep();
	step.onSubmit = ^(TGSecurityStepViewController *sender, NSString *text) {
		if ([text isEqualToString:password]) {
			[sender refuseWithMessage:TGStr_TwoStepAuth_TheHintCannotBeThePasswordItself()];
			return;
		}
		[weakSelf recoverPassword:password hint:text code:code fromStep:sender];
	};
	__weak TGSecurityStepViewController *weakStep = step;
	step.onSkip = ^{
		[weakSelf recoverPassword:password hint:nil code:code fromStep:weakStep];
	};
	[self.navigationController pushViewController:step animated:YES];
}

- (void)recoverPassword:(NSString *)password hint:(NSString *)hint code:(NSString *)code
			   fromStep:(TGSecurityStepViewController *)step {
	[step setBusy:YES];
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] tdRecoverPasswordWithRecoveryCode:code ?: @"" tdNewPassword:password ?: @"" tdNewHint:hint ?: @"" completion:^(TDPasswordState *state, TDError *error) {
										BOOL ok = !error;
										__strong typeof(weakSelf) strongSelf = weakSelf;
										if (!strongSelf)
											return;
										if (!ok) {
											if (step)
												[step refuseWithMessage:TGStr_TwoStepAuth_ThatCodeIsWrongOrHasExpired()];
											else
												TGPrivacyComplain(TGStr_TwoStepAuth_ThatCodeIsWrongOrHasExpired());
											return;
										}
										[strongSelf popToSelfAnimated:YES];
									}];
}

- (void)startPasswordReset {
	if (self.resettingPassword)
		return;
	self.resettingPassword = YES;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] resetPasswordWithCompletion:^(NSString *result, NSInteger date) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.resettingPassword = NO;
		if ([result isEqualToString:@"ok"]) {
			TGPrivacyComplain(TGStr_TwoStepAuth_PasswordHasBeenRemovedMessage());
			[strongSelf reload];
			[strongSelf startSetPassword];
			return;
		}
		if ([result isEqualToString:@"pending"]) {
			TGPrivacyComplain(TGStr_TwoStepAuth_PasswordWillBeRemovedOnFormat([strongSelf describeDate:date]));
			[strongSelf reload];
			return;
		}
		if ([result isEqualToString:@"declined"]) {
			TGPrivacyComplain(TGStr_TwoStepAuth_ResetAskAgainOnFormat([strongSelf describeDate:date]));
			[strongSelf reload];
			return;
		}
		TGPrivacyComplain(TGStr_TwoStepAuth_ResetCouldNotBeStartedMessage());
	}];
}

- (void)confirmStartingPasswordReset {
	__weak typeof(self) weakSelf = self;
	TGAlertView *alert = [[TGAlertView alloc] initWithTitle:TGStr_TwoStepAuth_RecoveryUnavailableResetTitle()
													message:TGStr_TwoStepAuth_RecoveryUnavailableResetText()
										  cancelButtonTitle:TGStr_Common_Cancel()
											  okButtonTitle:TGStr_TwoStepAuth_RecoveryUnavailableResetAction()
											completionBlock:^(bool okButtonPressed) {
												if (okButtonPressed)
													[weakSelf startPasswordReset];
											}];
	[alert show];
}

- (void)confirmDisablingPassword {
	__weak typeof(self) weakSelf = self;
	[self confirmWithTitle:nil
				   message:TGStr_TwoStepAuth_RemovePasswordConfirmText()
			   cancelTitle:TGStr_Common_Cancel()
				   okTitle:TGStr_TwoStepAuth_RemovePasswordConfirmTurnOff()
				   perform:^{
					   [weakSelf startDisablePassword];
				   }];
}

- (void)confirmCancellingReset {
	__weak typeof(self) weakSelf = self;
	[self confirmWithTitle:nil
				   message:TGStr_TwoStepAuth_CancelResetText()
			   cancelTitle:TGStr_Common_No()
				   okTitle:TGStr_TwoStepAuth_CancelResetTitle()
				   perform:^{
					   [weakSelf cancelPasswordReset];
				   }];
}

- (void)cancelPasswordReset {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] tdCancelPasswordResetWithCompletion:^(TDOk *result, TDError *error) {
		BOOL ok = !error;
		if (!ok) {
			TGPrivacyComplain(TGStr_TwoStepAuth_ResetCouldNotBeCalledOffMessage());
			return;
		}
		[weakSelf reload];
	}];
}

@end
