#import "TGLoginEmailViewController.h"
#import "TGLoginCoordinator.h"
#import "TGLoginEmailBridge.h"
#import "TGLoginEmailContent.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGLoginService.h"
#import "TGAlertView.h"
#import "TDLib.h"

@interface TGLoginEmailViewController () <TGLoginEmailBridge, TGLoginStepBusy>

@property (nonatomic, strong) TGLoginSession *session;
@property (nonatomic, copy) NSString *emailText;
@property (nonatomic, assign) BOOL busy;

@end

@implementation TGLoginEmailViewController

- (instancetype)initWithSession:(TGLoginSession *)session {
	self = [super init];
	if (self != nil) {
		_session = session;
		self.bridge = self;
		session.currentStep = TGLoginStepEmail;
		_emailText = @"";
	}
	return self;
}

#pragma mark - Bridge

- (TGLoginEmailContent *)content {
	TGLoginEmailContent *content = [[TGLoginEmailContent alloc] init];
	content.title = TGStr_CheckoutInfo_ReceiverInfoEmail();
	content.notice = TGStr_Login_AddEmailText();
	content.email = self.emailText ?: @"";
	content.placeholder = TGStr_CheckoutInfo_ReceiverInfoEmail();
	content.canNext = !self.busy && [TGLoginSession hasSubmittableInput:self.emailText ?: @""
																 forStep:TGLoginStepEmail
															  codeIsText:NO
													  expectedCodeLength:TGLoginDefaultCodeLength
															 countryCode:nil];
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

- (void)emailChanged:(NSString *)value {
	self.emailText = value ?: @"";
	[self refreshScreen];
}

- (void)next {
	if (self.busy)
		return;
	NSString *email = self.emailText ?: @"";
	if (![TGLoginSession hasSubmittableInput:email
									 forStep:TGLoginStepEmail
								  codeIsText:NO
						  expectedCodeLength:TGLoginDefaultCodeLength
								 countryCode:nil])
		return;

	self.busy = YES;
	[self refreshScreen];
	__weak TGLoginEmailViewController *weakSelf = self;
	[TGLoginService setAuthenticationEmailAddress:email completion:^(TDAuthorizationStateWaitEmailCode *state, TDError *error) {
		TGLoginEmailViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		strongSelf.busy = NO;
		NSString *pattern = error ? nil : state.codeInfo.emailAddressPattern;
		if (![TGLoginSession emailPatternAccepted:pattern]) {
			[strongSelf refreshScreen];
			[strongSelf showMessage:TGStr_Login_EmailAddressNotAcceptedMessage()];
			return;
		}
		strongSelf.session.emailPattern = pattern;
		[strongSelf refreshScreen];
		if (strongSelf.onCodeRequested)
			strongSelf.onCodeRequested();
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
