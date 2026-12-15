#import "TGLoginNewPasswordViewController.h"
#import "TGLoginCoordinator.h"
#import "TGLoginNewPasswordBridge.h"
#import "TGLoginNewPasswordContent.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGLoginService.h"
#import "TGAlertView.h"
#import "TDLib.h"

@interface TGLoginNewPasswordViewController () <TGLoginNewPasswordBridge, TGLoginStepBusy>

@property (nonatomic, strong) TGLoginSession *session;
@property (nonatomic, copy) NSString *valueText;
@property (nonatomic, assign) BOOL busy;

@end

@implementation TGLoginNewPasswordViewController

- (instancetype)initWithSession:(TGLoginSession *)session step:(TGLoginStep)step {
	self = [super init];
	if (self != nil) {
		_session = session;
		_step = step;
		self.bridge = self;
		session.currentStep = step;
		_valueText = @"";
	}
	return self;
}

#pragma mark - Bridge

- (TGLoginNewPasswordContent *)content {
	TGLoginNewPasswordContent *content = [[TGLoginNewPasswordContent alloc] init];
	content.busy = self.busy;
	content.value = self.valueText ?: @"";
	content.nextTitle = TGStr_Common_Next();
	switch (self.step) {
		case TGLoginStepNewPassword:
			content.title = TGStr_TwoFactorSetup_PasswordRecovery_Title();
			content.notice = TGStr_TwoFactorSetup_PasswordRecovery_Text();
			content.placeholder = TGStr_TwoFactorSetup_PasswordRecovery_PlaceholderPassword();
			content.secure = YES;
			content.canNext = self.valueText.length > 0 && !self.busy;
			content.hasSkip = NO;
			break;
		case TGLoginStepNewPasswordConfirm:
			content.title = TGStr_TwoFactorSetup_Password_PlaceholderConfirmPassword();
			content.notice = TGStr_TwoStepAuth_SetupPasswordConfirmPassword();
			content.placeholder = TGStr_LoginPassword_PasswordPlaceholder();
			content.secure = YES;
			content.canNext = self.valueText.length > 0 && !self.busy;
			content.hasSkip = NO;
			break;
		case TGLoginStepNewPasswordHint:
			content.title = TGStr_TwoStepAuth_HintPlaceholder();
			content.notice = TGStr_TwoStepAuth_AddHintDescription();
			content.placeholder = TGStr_TwoStepAuth_HintPlaceholder();
			content.secure = NO;
			content.canNext = !self.busy;
			content.hasSkip = YES;
			content.skipTitle = TGStr_TwoStepAuth_SkipThisStep();
			break;
		default:
			break;
	}
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	completion(nil);
}

- (void)back {
	if (self.busy)
		return;
	if (self.onBack)
		self.onBack();
}

- (void)valueChanged:(NSString *)value {
	self.valueText = value ?: @"";
	[self refreshScreen];
}

- (void)next {
	if (self.busy)
		return;
	switch (self.step) {
		case TGLoginStepNewPassword:
			if (self.valueText.length == 0)
				return;
			self.session.pendingNewPassword = self.valueText;
			if (self.onNext)
				self.onNext();
			return;
		case TGLoginStepNewPasswordConfirm:
			if (![TGLoginSession confirmationMatches:self.valueText pendingPassword:self.session.pendingNewPassword]) {
				self.valueText = @"";
				[self refreshScreen];
				[self showMessage:TGStr_TwoStepAuth_SetupPasswordConfirmFailed()];
				return;
			}
			if (self.onNext)
				self.onNext();
			return;
		case TGLoginStepNewPasswordHint:
			if (![TGLoginSession hintIsAllowed:self.valueText forPassword:self.session.pendingNewPassword]) {
				self.valueText = @"";
				[self refreshScreen];
				[self showMessage:TGStr_TwoStepAuth_TheHintCannotBeThePasswordItself()];
				return;
			}
			[self finishWithHint:self.valueText.length > 0 ? self.valueText : nil];
			return;
		default:
			return;
	}
}

- (void)skip {
	if (self.busy)
		return;
	[self finishWithHint:nil];
}

#pragma mark - Finish

- (void)finishWithHint:(NSString *)hint {
	NSString *password = self.session.pendingNewPassword;
	NSString *recoveryCode = self.session.verifiedRecoveryCode;
	if (![TGLoginSession canFinishNewPasswordWithRecoveryCode:recoveryCode password:password]) {
		[self showMessage:TGStr_Login_UnknownError()];
		return;
	}
	self.busy = YES;
	[self refreshScreen];
	__weak TGLoginNewPasswordViewController *weakSelf = self;
	[TGLoginService recoverAuthenticationPasswordWithRecoveryCode:recoveryCode newPassword:password newHint:(hint.length ? hint : @"") completion:^(__unused TDOk *ok, TDError *error) {
		TGLoginNewPasswordViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		strongSelf.busy = NO;
		if (error) {
			[strongSelf refreshScreen];
			[strongSelf showMessage:TGStr_Login_UnknownError()];
			return;
		}
		strongSelf.session.pendingNewPassword = nil;
		strongSelf.session.verifiedRecoveryCode = nil;
		[strongSelf refreshScreen];
	}];
}

- (void)showMessage:(NSString *)message {
	TGAlertView *alert = [[TGAlertView alloc] initWithTitle:@""
													message:message
												   delegate:nil
										  cancelButtonTitle:TGStr_Common_OK()
										  otherButtonTitles:nil];
	[alert show];
}

@end
