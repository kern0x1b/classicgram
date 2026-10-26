#import "TGPasswordCheckOutcome.h"
#import "TGGroupedCaption.h"
#import "TGListBackground.h"
#import "TGPrivacyViewController.h"
#import "TGDateUtils.h"
#import "TGPrivacyViewControllerInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Privacy.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGSessionsViewController.h"
#import "TGPasscodeLock.h"
#import "TGSecurityStepViewController.h"
#import "TGRecoveryEmailCodeConfirmation.h"

static const NSInteger kDisablePasswordAlertTag = 78;
static const NSInteger kStartPasswordResetAlertTag = 79;

#pragma mark - two-step verification

@interface TGTwoStepViewController () <UIAlertViewDelegate>
@property (nonatomic, strong) NSDictionary *state;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, strong, getter=pendingPassword) NSString *newPassword;
@property (nonatomic, strong) NSString *pendingHint;
@property (nonatomic, strong) NSString *pendingOldPassword;
@property (nonatomic, assign) BOOL resettingPassword;
@end

@implementation TGTwoStepViewController

- (instancetype)init {
	return [super initWithStyle:UITableViewStyleGrouped];
}

- (void)viewDidLoad {
	[super viewDidLoad];
	self.title = TGStr_PrivacySettings_TwoStepAuth();
	if ([self respondsToSelector:@selector(setEdgesForExtendedLayout:)])
		self.edgesForExtendedLayout = UIRectEdgeNone;
	self.tableView.backgroundColor = TGGroupedListBackground();
	self.tableView.rowHeight = 44;
	[self reload];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
	[self reload];
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] passwordStateWithCompletion:^(NSDictionary *state) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		if ([state isKindOfClass:[NSDictionary class]])
			strongSelf.state = state;
		[strongSelf.tableView reloadData];
	}];
}

- (BOOL)hasPassword {
	return [self.state[@"hasPassword"] boolValue];
}

- (NSString *)hint {
	id hint = self.state[@"hint"];
	return [hint isKindOfClass:[NSString class]] ? hint : @"";
}

- (NSString *)pendingEmailPattern {
	id pattern = self.state[@"recoveryEmailPattern"];
	if ([pattern isKindOfClass:[NSString class]] && [pattern length])
		return pattern;
	return nil;
}

- (BOOL)hasRecoveryEmail {
	return [self.state[@"hasRecoveryEmail"] boolValue];
}

- (NSInteger)pendingResetDate {
	id date = self.state[@"pendingResetDate"];
	return [date isKindOfClass:[NSNumber class]] ? [date integerValue] : 0;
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

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
	if (!self.loaded)
		return 1;
	return [self hasPassword] ? 3 : 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	if (!self.loaded)
		return 0;
	if (![self hasPassword])
		return 1;
	if (section == 0)
		return [self hint].length ? 2 : 1;
	if (section == 1)
		return 2;
	return [self showsResetRow] ? 2 : 1;
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
	if (!self.loaded)
		return TGStr_TwoStepAuth_FooterLoading();
	if (![self hasPassword])
		return TGStr_TwoStepAuth_NoPasswordFooter();
	if (section == 0) {
		NSString *pending = [self pendingEmailPattern];
		if (pending)
			return TGStr_TwoStepAuth_PendingEmailCodeFooterFormat(pending);
		if (![self hasRecoveryEmail])
			return TGStr_TwoStepAuth_NoRecoveryEmailFooter();
		return nil;
	}
	if (section == 2) {
		NSInteger pending = [self pendingResetDate];
		if (pending > 0)
			return TGStr_TwoStepAuth_PendingResetFooterFormat([self describeDate:pending]);
		if ([self showsResetRow])
			return TGStr_TwoStepAuth_RemovePasswordWithRecoveryFooter();
		return TGStr_TwoStepAuth_RemovePasswordFooter();
	}
	return nil;
}

- (CGFloat)tableView:(UITableView *)tableView heightForFooterInSection:(NSInteger)section {
	return TGGroupedTableFooterHeight(tableView, [self tableView:tableView titleForFooterInSection:section]);
}

- (UIView *)tableView:(UITableView *)tableView viewForFooterInSection:(NSInteger)section {
	NSString *caption = [self tableView:tableView titleForFooterInSection:section];
	TGTheme *theme = [TGTheme shared];
	return [theme groupedCommentViewWithText:caption width:tableView.bounds.size.width];
}

- (UITableViewCell *)plainCellFor:(UITableView *)tableView identifier:(NSString *)identifier {
	UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:identifier];
	if (!cell)
		cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1
									  reuseIdentifier:identifier];
	[[TGTheme shared] styleCell:cell];
	cell.accessoryType = UITableViewCellAccessoryNone;
	cell.accessoryView = nil;
	cell.textLabel.textAlignment = TGLocalizedLeadingTextAlignment();
	cell.textLabel.font = [UIFont boldSystemFontOfSize:17];
	cell.textLabel.textColor = [[TGTheme shared] groupedTitleColour];
	cell.textLabel.highlightedTextColor = [UIColor whiteColor];
	cell.detailTextLabel.text = @"";
	cell.detailTextLabel.font = [UIFont systemFontOfSize:16];
	cell.detailTextLabel.textColor = [[TGTheme shared] cellDetailColour];
	cell.selectionStyle = UITableViewCellSelectionStyleBlue;
	return cell;
}

- (void)configureSetPasswordCell:(UITableViewCell *)cell {
	cell.textLabel.text = TGStr_TwoStepAuth_SetPassword();
	cell.textLabel.textAlignment = TGLocalizedLeadingTextAlignment();
	cell.textLabel.textColor = [[TGTheme shared] groupedActionColour];
	cell.textLabel.highlightedTextColor = [UIColor whiteColor];
}

- (void)configureStatusCell:(UITableViewCell *)cell atRow:(NSInteger)row {
	if (row == 0) {
		cell.textLabel.text = TGStr_LoginPassword_PasswordPlaceholder();
		cell.detailTextLabel.text = TGStr_PrivacySettings_PasscodeOn();
		cell.selectionStyle = UITableViewCellSelectionStyleNone;
		return;
	}
	cell.textLabel.text = TGStr_TwoStepAuth_HintPlaceholder();
	cell.detailTextLabel.text = [self hint];
	cell.selectionStyle = UITableViewCellSelectionStyleNone;
}

- (void)configureActionCell:(UITableViewCell *)cell atRow:(NSInteger)row {
	if (row == 0) {
		cell.textLabel.text = TGStr_TwoStepAuth_ChangePassword();
	} else {
		NSString *pending = [self pendingEmailPattern];
		if (pending)
			cell.textLabel.text = TGStr_TwoStepAuth_EnterEmailCode();
		else
			cell.textLabel.text = [self hasRecoveryEmail]
				? TGStr_TwoStepAuth_ChangeEmail()
				: TGStr_TwoStepAuth_SetupEmail();
	}
	cell.textLabel.textAlignment = TGLocalizedLeadingTextAlignment();
	cell.textLabel.textColor = [[TGTheme shared] groupedActionColour];
	cell.textLabel.highlightedTextColor = [UIColor whiteColor];
}

- (void)configureResetCell:(UITableViewCell *)cell {
	BOOL awaitingCancellableReset = [self pendingResetDate] > 0 && ![self resetPasswordReady];
	[TGIcons actionButtonInCell:cell
						  title:awaitingCancellableReset
								  ? TGStr_TwoStepAuth_CancelResetTitle()
								  : TGStr_TwoStepAuth_RecoveryUnavailableResetTitle()
						   kind:awaitingCancellableReset ? TGActionButtonKindNeutral
														 : TGActionButtonKindDestructive
						 target:self
						 action:@selector(resetRowPressed)];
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

- (void)configureTurnOffCell:(UITableViewCell *)cell {
	[TGIcons actionButtonInCell:cell
						  title:TGStr_TwoStepAuth_RemovePassword()
						   kind:TGActionButtonKindDestructive
						 target:self
						 action:@selector(confirmDisablingPassword)];
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
	if ([self hasPassword] && indexPath.section == 2)
		return TGActionRowHeight();
	return 44;
}

- (UITableViewCell *)tableView:(UITableView *)tableView
		 cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	UITableViewCell *cell = [self plainCellFor:tableView identifier:@"row"];
	if (indexPath.section != 2 || ![self hasPassword])
		[TGIcons removeActionButtonFromCell:cell];

	if (![self hasPassword]) {
		[self configureSetPasswordCell:cell];
		return cell;
	}
	if (indexPath.section == 0) {
		[self configureStatusCell:cell atRow:indexPath.row];
		return cell;
	}
	if (indexPath.section == 1) {
		[self configureActionCell:cell atRow:indexPath.row];
		return cell;
	}
	if (indexPath.row == 1) {
		[self configureResetCell:cell];
		return cell;
	}
	[self configureTurnOffCell:cell];
	return cell;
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
	self.newPassword = password;
	self.pendingHint = hint;
	self.pendingOldPassword = oldPassword;
	NSString *message = TGStr_TwoStepAuth_EmailSkipAlert();
	UIAlertView *alert = [[UIAlertView alloc] initWithTitle:nil
													message:message
												   delegate:self
										  cancelButtonTitle:TGStr_Common_Cancel()
										  otherButtonTitles:TGStr_Login_CancelPhoneVerificationContinue(), nil];
	alert.tag = (NSInteger)(hint.length ? 1 : 2);
	[alert show];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (buttonIndex == alertView.cancelButtonIndex) {
		if (alertView.tag != 77 && alertView.tag != kDisablePasswordAlertTag && alertView.tag != kStartPasswordResetAlertTag) {
			self.newPassword = nil;
			self.pendingHint = nil;
			self.pendingOldPassword = nil;
		}
		return;
	}
	if (alertView.tag == 77) {
		[self cancelPasswordReset];
		return;
	}
	if (alertView.tag == kDisablePasswordAlertTag) {
		[self startDisablePassword];
		return;
	}
	if (alertView.tag == kStartPasswordResetAlertTag) {
		[self startPasswordReset];
		return;
	}
	[self commitPassword:self.newPassword hint:self.pendingHint email:nil
			 oldPassword:self.pendingOldPassword
				fromStep:nil];
	self.newPassword = nil;
	self.pendingHint = nil;
	self.pendingOldPassword = nil;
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
							completion:^(NSDictionary *state) {
								__strong typeof(weakSelf) strongSelf = weakSelf;
								if (!strongSelf)
									return;
								if (![state isKindOfClass:[NSDictionary class]]) {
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
								id pattern = state[@"recoveryEmailPattern"];
								if ([pattern isKindOfClass:[NSString class]] && [pattern length]) {
									[strongSelf.tableView reloadData];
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
		[[TGClient shared] checkRecoveryEmailCode:text completion:^(NSDictionary *state) {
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
		[[TGClient shared] resendRecoveryEmailCodeWithCompletion:^(NSDictionary *state) {
			__strong TGSecurityStepViewController *innerCode = weakCode;
			if (innerCode)
				[innerCode setBusy:NO];
			TGPrivacyComplain(state ? TGStr_TwoStepAuth_CodeSentAgainMessage()
									: TGStr_TwoStepAuth_CodeNotSentAgainMessage());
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
		[[TGClient shared] setRecoveryEmail:text password:password
								 completion:^(NSDictionary *state) {
									 __strong typeof(weakSelf) strongSelf = weakSelf;
									 if (!strongSelf)
										 return;
									 if (![state isKindOfClass:[NSDictionary class]]) {
										 [sender refuseWithMessage:TGStr_TwoStepAuth_TheAddressCouldNotBeSaved()];
										 return;
									 }
									 strongSelf.state = state;
									 id pattern = state[@"recoveryEmailPattern"];
									 if ([pattern isKindOfClass:[NSString class]] && [pattern length]) {
										 [strongSelf.tableView reloadData];
										 [sender setBusy:NO];
										 [strongSelf askRecoveryCodeForPattern:pattern replacingStep:sender];
										 return;
									 }
									 [strongSelf popToSelfAnimated:YES];
								 }];
	};
	[self.navigationController pushViewController:step animated:YES];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];
	if (!self.loaded)
		return;

	if (![self hasPassword]) {
		[self startSetPassword];
		return;
	}
	if (indexPath.section == 1) {
		if (indexPath.row == 0) {
			[self startChangePassword];
			return;
		}
		NSString *pending = [self pendingEmailPattern];
		if (pending)
			[self askRecoveryCodeForPattern:pending replacingStep:nil];
		else
			[self startSetRecoveryEmail];
		return;
	}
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
		[[TGClient shared] checkRecoveryCode:text completion:^(BOOL ok) {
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
	[[TGClient shared] recoverPasswordWithCode:code newPassword:password hint:hint
									completion:^(BOOL ok) {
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
	NSString *message = TGStr_TwoStepAuth_RecoveryUnavailableResetText();
	UIAlertView *alert = [[UIAlertView alloc] initWithTitle:TGStr_TwoStepAuth_RecoveryUnavailableResetTitle()
													 message:message
													delegate:self
										   cancelButtonTitle:TGStr_Common_Cancel()
										   otherButtonTitles:TGStr_TwoStepAuth_RecoveryUnavailableResetAction(), nil];
	alert.tag = kStartPasswordResetAlertTag;
	[alert show];
}

- (void)confirmDisablingPassword {
	NSString *message = TGStr_TwoStepAuth_RemovePasswordConfirmText();
	UIAlertView *alert = [[UIAlertView alloc] initWithTitle:nil
													message:message
												   delegate:self
										  cancelButtonTitle:TGStr_Common_Cancel()
										  otherButtonTitles:TGStr_TwoStepAuth_RemovePasswordConfirmTurnOff(), nil];
	alert.tag = kDisablePasswordAlertTag;
	[alert show];
}

- (void)confirmCancellingReset {
	NSString *message = TGStr_TwoStepAuth_CancelResetText();
	UIAlertView *alert = [[UIAlertView alloc] initWithTitle:nil
													message:message
												   delegate:self
										  cancelButtonTitle:TGStr_Common_No()
										  otherButtonTitles:TGStr_TwoStepAuth_CancelResetTitle(), nil];
	alert.tag = 77;
	[alert show];
}

- (void)cancelPasswordReset {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] cancelPasswordResetWithCompletion:^(BOOL ok) {
		if (!ok) {
			TGPrivacyComplain(TGStr_TwoStepAuth_ResetCouldNotBeCalledOffMessage());
			return;
		}
		[weakSelf reload];
	}];
}

@end
