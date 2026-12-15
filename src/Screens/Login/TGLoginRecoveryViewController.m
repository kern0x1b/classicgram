#import "TGLoginRecoveryViewController.h"
#import "TGLoginCoordinator.h"
#import "TGLoginRecoveryBridge.h"
#import "TGLoginRecoveryContent.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGLoginService.h"
#import "TGAlertView.h"
#import "TDLib.h"

@interface TGLoginRecoveryViewController () <TGLoginRecoveryBridge, TGLoginStepBusy>

@property (nonatomic, strong) TGLoginSession *session;
@property (nonatomic, copy) NSString *codeText;
@property (nonatomic, assign) BOOL busy;

@end

@implementation TGLoginRecoveryViewController

- (instancetype)initWithSession:(TGLoginSession *)session {
	self = [super init];
	if (self != nil) {
		_session = session;
		self.bridge = self;
		session.currentStep = TGLoginStepRecoveryCode;
		_codeText = @"";
	}
	return self;
}

#pragma mark - Bridge

- (TGLoginRecoveryContent *)content {
	TGLoginRecoveryContent *content = [[TGLoginRecoveryContent alloc] init];
	NSString *pattern = self.session.recoveryEmailPattern;
	content.title = TGStr_TwoStepAuth_RecoveryTitle();
	content.notice = pattern.length > 0 ? TGStr_Login_RecoveryCodeNoticeWithEmail(pattern) : TGStr_Login_RecoveryCodeNotice();
	content.code = self.codeText ?: @"";
	content.placeholder = TGStr_Login_Code();
	content.canNext = self.codeText.length >= 4 && !self.busy;
	content.busy = self.busy;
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

- (void)codeChanged:(NSString *)value {
	self.codeText = value ?: @"";
	[self refreshScreen];
}

- (void)next {
	if (self.busy)
		return;
	NSString *code = self.codeText ?: @"";
	if (code.length == 0) {
		[self showMessage:TGStr_Login_InvalidCodeError()];
		return;
	}
	self.busy = YES;
	[self refreshScreen];
	__weak TGLoginRecoveryViewController *weakSelf = self;
	[TGLoginService checkAuthenticationPasswordRecoveryCode:code completion:^(__unused TDOk *ok, TDError *error) {
		TGLoginRecoveryViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		strongSelf.busy = NO;
		if (error) {
			strongSelf.codeText = @"";
			[strongSelf refreshScreen];
			[strongSelf showMessage:TGStr_Login_InvalidCodeError()];
			return;
		}
		strongSelf.session.verifiedRecoveryCode = code;
		[strongSelf refreshScreen];
		if (strongSelf.onVerified)
			strongSelf.onVerified();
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
