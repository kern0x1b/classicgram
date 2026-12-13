#import "TGLoginPasswordViewController.h"
#import "TGLoginPasswordBridge.h"
#import "TGLoginPasswordContent.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGLoginService.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TDLib.h"

// The delete confirmation raised from the reset options. Its Delete button is the
// first other button; only that button runs the deletion.
static const NSInteger kLoginPasswordDeleteAlertTag = 93;

@interface TGLoginPasswordViewController () <TGLoginPasswordBridge, UIAlertViewDelegate>

@property (nonatomic, strong) TGLoginSession *session;
@property (nonatomic, copy) NSString *passwordText;
@property (nonatomic, assign) BOOL busy;
@property (nonatomic, strong) TGActionSheet *resetSheet;

@end

@implementation TGLoginPasswordViewController

- (instancetype)initWithSession:(TGLoginSession *)session {
	self = [super init];
	if (self != nil) {
		_session = session;
		self.bridge = self;
		session.currentStep = TGLoginStepPassword;
		_passwordText = @"";
	}
	return self;
}

#pragma mark - Bridge

- (TGLoginPasswordContent *)content {
	TGLoginPasswordContent *content = [[TGLoginPasswordContent alloc] init];
	NSString *notice = TGStr_LoginPassword_PasswordHelp();
	NSString *hint = self.session.passwordHint;
	if (hint.length > 0)
		notice = [notice stringByAppendingFormat:@"\n\n%@ %@", TGStr_LoginPassword_PasswordHint(), hint];
	content.title = TGStr_TwoStepAuth_EnterPasswordTitle();
	content.notice = notice;
	content.password = self.passwordText ?: @"";
	content.placeholder = TGStr_LoginPassword_PasswordPlaceholder();
	content.canNext = self.passwordText.length > 0 && !self.busy;
	content.busy = self.busy;
	content.forgotTitle = TGStr_LoginPassword_ForgotPassword();
	content.canForgot = !self.busy;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	completion(nil);
}

- (void)back {
	if (self.busy)
		return;
	[TGLoginService logOutWithCompletion:^(__unused TDOk *ok, TDError *error) {
		if (error)
			[self showMessage:TGStr_Login_StartOverFailedMessage()];
	}];
	if (self.onBack)
		self.onBack();
}

- (void)passwordChanged:(NSString *)value {
	self.passwordText = value ?: @"";
	[self refreshScreen];
}

- (void)next {
	if (self.busy || self.passwordText.length == 0)
		return;
	self.busy = YES;
	[self refreshScreen];
	__weak TGLoginPasswordViewController *weakSelf = self;
	[TGLoginService sendPassword:self.passwordText completion:^(TDError *error, NSInteger retryAfterSeconds) {
		TGLoginPasswordViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		strongSelf.busy = NO;
		if (error) {
			strongSelf.passwordText = @"";
			[strongSelf showMessage:[strongSelf messageForError:TGStr_TwoStepAuth_ThatPasswordIsWrong() retryAfterSeconds:retryAfterSeconds]];
		}
		[strongSelf refreshScreen];
	}];
}

- (void)forgot {
	if (self.busy)
		return;
	self.busy = YES;
	[self refreshScreen];
	__weak TGLoginPasswordViewController *weakSelf = self;
	[TGLoginService requestAuthenticationPasswordRecoveryWithCompletion:^(__unused TDOk *ok, TDError *error) {
		TGLoginPasswordViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		strongSelf.busy = NO;
		[strongSelf refreshScreen];
		if ([TGLoginSession forgotOutcomeForError:error != nil] == TGLoginForgotOutcomeResetOptions) {
			[strongSelf showPasswordResetOptions];
			return;
		}
		if (strongSelf.onRecovery)
			strongSelf.onRecovery();
	}];
}

#pragma mark - Reset options and account deletion

// The reset sheet offered when recovery is not possible. Only its Delete item
// leads on, and only to the confirmation below.
- (void)showPasswordResetOptions {
	NSArray *actions = @[ [[TGActionSheetAction alloc] initWithTitle:TGStr_DeleteAccount_ConfirmationAlertDelete() action:@"delete" type:TGActionSheetActionTypeDestructive],
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:@"cancel" type:TGActionSheetActionTypeCancel] ];

	__weak TGLoginPasswordViewController *weakSelf = self;
	TGActionSheet *sheet = [TGActionSheet alloc];
	sheet = [sheet initWithTitle:TGStr_LoginPassword_NoRecoveryEmailOptions()
						 actions:actions
					 actionBlock:^(__unused id target, NSString *action) {
						 TGLoginPasswordViewController *strongSelf = weakSelf;
						 if (strongSelf == nil)
							 return;
						 if ([action isEqualToString:@"delete"])
							 [strongSelf confirmAccountDeletion];
						 else
							 [strongSelf focusRequestedField];
					 }
						  target:self];
	self.resetSheet = sheet;
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1) inView:self.view];
}

// The deletion is only ever requested from this confirmation, and only its
// Delete button leads to deleteAccountNow.
- (void)confirmAccountDeletion {
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:TGStr_DeleteAccount_ConfirmationAlertDelete()
						 message:TGStr_DeleteAccount_ConfirmationAlertText()
						delegate:self
			   cancelButtonTitle:TGStr_Common_Cancel()
			   otherButtonTitles:TGStr_Common_Delete(), nil];
	alert.tag = kLoginPasswordDeleteAlertTag;
	[alert show];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
	if ([TGLoginSession deletionConfirmedForAlertTag:alertView.tag
										 buttonIndex:buttonIndex
										   deleteTag:kLoginPasswordDeleteAlertTag
									deleteButtonIndex:alertView.firstOtherButtonIndex])
		[self deleteAccountNow];
}

- (void)deleteAccountNow {
	self.busy = YES;
	[self refreshScreen];
	__weak TGLoginPasswordViewController *weakSelf = self;
	[TGLoginService deleteAccountAfterForgottenPasswordWithCompletion:^(__unused TDOk *ok, TDError *error) {
		TGLoginPasswordViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		strongSelf.busy = NO;
		if (!error) {
			if (strongSelf.onAccountDeleted)
				strongSelf.onAccountDeleted();
		} else {
			[strongSelf refreshScreen];
			[strongSelf showMessage:TGStr_DeleteAccount_CouldNotBeDeletedMessage()];
		}
	}];
}

#pragma mark - Messages

- (NSString *)messageForError:(NSString *)genericMessage retryAfterSeconds:(NSInteger)retryAfterSeconds {
	if (![TGLoginSession errorShowsFloodWaitForRetryAfterSeconds:retryAfterSeconds])
		return genericMessage;
	return TGStr_Login_FloodWait(retryAfterSeconds);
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
