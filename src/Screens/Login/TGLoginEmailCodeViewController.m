#import "TGLoginEmailCodeViewController.h"
#import "TGLoginCoordinator.h"
#import "TGLoginEmailCodeBridge.h"
#import "TGLoginEmailCodeContent.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGLoginService.h"
#import "TGResendCountdown.h"
#import "TGAlertView.h"
#import "TDLib.h"

@interface TGLoginEmailCodeViewController () <TGLoginEmailCodeBridge, TGLoginStepBusy>

@property (nonatomic, strong) TGLoginSession *session;
@property (nonatomic, copy) NSString *codeText;
@property (nonatomic, assign) BOOL busy;
@property (nonatomic, strong) TGResendCountdown *resendCountdown;

@end

@implementation TGLoginEmailCodeViewController

- (instancetype)initWithSession:(TGLoginSession *)session pattern:(NSString *)pattern {
	self = [super init];
	if (self != nil) {
		_session = session;
		self.bridge = self;
		session.currentStep = TGLoginStepEmailCode;
		session.emailPattern = pattern;
		session.suppressResendButton = NO;
		_codeText = @"";
	}
	return self;
}

- (void)dealloc {
	[self.resendCountdown stop];
}

#pragma mark - Bridge

- (TGLoginEmailCodeContent *)content {
	TGLoginEmailCodeContent *content = [[TGLoginEmailCodeContent alloc] init];
	NSString *pattern = self.session.emailPattern ?: @"";
	BOOL counting = self.session.resendSeconds > 0;
	content.title = TGStr_Login_EnterCodeEmailTitle();
	content.notice = TGStr_Login_EnterCodeEmailText(pattern);
	content.code = self.codeText ?: @"";
	content.placeholder = TGStr_Login_Code();
	content.canNext = !self.busy && [TGLoginSession hasSubmittableInput:self.codeText ?: @""
																 forStep:TGLoginStepEmailCode
															  codeIsText:NO
													  expectedCodeLength:self.session.expectedCodeLength
															 countryCode:nil];
	content.busy = self.busy;
	if (counting) {
		int minutes = (int)self.session.resendSeconds / 60;
		int seconds = (int)self.session.resendSeconds % 60;
		content.resendTitle = TGStr_Login_ResendEmailCountdownFormat(minutes, seconds);
	} else {
		content.resendTitle = TGStr_Login_Email_ResetTitle();
	}
	content.canResend = !counting && !self.session.suppressResendButton && !self.busy;
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak TGLoginEmailCodeViewController *weakSelf = self;
	[TGLoginService authenticationEmailStateWithCompletion:^(TDAuthorizationStateWaitEmailCode *state, TDError *error) {
		TGLoginEmailCodeViewController *strongSelf = weakSelf;
		if (strongSelf == nil || error)
			return;
		[strongSelf applyEmailState:state];
	}];
	completion(nil);
}

- (void)back {
	if (self.busy)
		return;
	[self stopCountdown];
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
	if (![TGLoginSession hasSubmittableInput:code
									 forStep:TGLoginStepEmailCode
								  codeIsText:NO
						  expectedCodeLength:self.session.expectedCodeLength
								 countryCode:nil])
		return;

	self.busy = YES;
	[self refreshScreen];
	__weak TGLoginEmailCodeViewController *weakSelf = self;
	[TGLoginService checkAuthenticationEmailCode:code completion:^(TDError *error) {
		TGLoginEmailCodeViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		strongSelf.busy = NO;
		if (error) {
			strongSelf.codeText = @"";
			[strongSelf refreshScreen];
			[strongSelf showMessage:TGStr_Login_InvalidCodeError()];
			return;
		}
		[strongSelf refreshScreen];
	}];
}

- (void)resend {
	if (self.busy || self.session.resendSeconds > 0 || self.session.suppressResendButton)
		return;
	self.busy = YES;
	[self refreshScreen];
	__weak TGLoginEmailCodeViewController *weakSelf = self;
	[TGLoginService resetAuthenticationEmailAddressWithCompletion:^(__unused TDOk *ok, TDError *error) {
		TGLoginEmailCodeViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		strongSelf.busy = NO;
		if (!error) {
			if (strongSelf.onResetToEmail)
				strongSelf.onResetToEmail();
			return;
		}
		[strongSelf refreshScreen];
		[strongSelf showMessage:TGStr_Login_EmailResetFailedMessage()];
	}];
}

#pragma mark - Resend state

- (void)applyEmailState:(TDAuthorizationStateWaitEmailCode *)state {
	TDEmailAddressResetState *resetState = state.emailAddressResetState;
	TGLoginEmailResetState kind = TGLoginEmailResetStateUnavailable;
	NSInteger resetIn = 0;
	if (resetState.kind == TDEmailAddressResetStateKindEmailAddressResetStatePending) {
		kind = TGLoginEmailResetStatePending;
		resetIn = ((TDEmailAddressResetStatePending *)resetState).resetIn;
	} else if (resetState.kind == TDEmailAddressResetStateKindEmailAddressResetStateAvailable) {
		kind = TGLoginEmailResetStateAvailable;
	}

	[self stopCountdown];
	if ([self.session applyEmailResetState:kind resetIn:resetIn])
		[self startCountdownWithSeconds:resetIn];
	[self refreshScreen];
}

- (void)startCountdownWithSeconds:(NSInteger)seconds {
	__weak TGLoginEmailCodeViewController *weakSelf = self;
	TGResendCountdown *countdown = [[TGResendCountdown alloc] init];
	countdown.onTick = ^(NSInteger secondsRemaining) {
		TGLoginEmailCodeViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		strongSelf.session.resendSeconds = secondsRemaining;
		[strongSelf refreshScreen];
	};
	countdown.onFinished = ^{
		TGLoginEmailCodeViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		strongSelf.session.resendSeconds = 0;
		[strongSelf refreshScreen];
	};
	self.resendCountdown = countdown;
	[countdown startWithSeconds:seconds];
}

- (void)stopCountdown {
	[self.resendCountdown stop];
	self.resendCountdown = nil;
	self.session.resendSeconds = 0;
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
