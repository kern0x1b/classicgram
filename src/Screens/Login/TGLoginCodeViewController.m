#import "TGLoginCodeViewController.h"
#import "TGLoginCoordinator.h"
#import "TGLoginCodeBridge.h"
#import "TGLoginCodeContent.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGLoginService.h"
#import "TGAccountDerivation.h"
#import "TGResendCountdown.h"
#import "TGAlertView.h"
#import "TDLib.h"

typedef enum {
	TGLoginCodeCallIdle = 0,
	TGLoginCodeCallRequesting = 1,
	TGLoginCodeCallSent = 2
} TGLoginCodeCallState;

@interface TGLoginCodeViewController () <TGLoginCodeBridge, TGLoginStepBusy>

@property (nonatomic, strong) TGLoginSession *session;
@property (nonatomic, copy) NSString *codeText;
@property (nonatomic, copy) NSString *noticeText;
@property (nonatomic, strong) TDAuthenticationCodeType *nextCodeType;
@property (nonatomic, strong) TGResendCountdown *resendCountdown;
@property (nonatomic, assign) BOOL busy;

@end

@implementation TGLoginCodeViewController

- (instancetype)initWithSession:(TGLoginSession *)session {
	self = [super init];
	if (self != nil) {
		_session = session;
		self.bridge = self;
		session.currentStep = TGLoginStepCode;
		session.suppressResendButton = NO;
		[session applyCodeKind:TGLoginCodeKindNumeric];
		session.expectedCodeLength = TGLoginDefaultCodeLength;
		session.nextCodeTypeTitle = nil;
		session.callRequestState = TGLoginCodeCallIdle;
		_codeText = @"";
		_noticeText = TGStr_Login_EnterCodeSMSText(session.savedPhoneNumber ?: @"");
		[self startResendCountdownWithSeconds:60];
	}
	return self;
}

- (void)dealloc {
	[self.resendCountdown stop];
}

#pragma mark - Bridge

- (TGLoginCodeContent *)content {
	TGLoginCodeContent *content = [[TGLoginCodeContent alloc] init];
	NSString *phone = self.session.savedPhoneNumber ?: @"";
	BOOL codeIsText = self.session.codeIsText;
	content.title = phone.length > 0 ? phone : TGStr_Login_EnterCodeSMSTitle();
	content.notice = self.noticeText;
	content.code = self.codeText ?: @"";
	content.codeLength = self.session.expectedCodeLength;
	content.numeric = !codeIsText;
	if (codeIsText)
		content.placeholder = self.session.codeIsPhrase ? TGStr_Login_EnterPhrasePlaceholder() : TGStr_Login_EnterWordPlaceholder();
	else
		content.placeholder = TGStr_Login_Code();
	content.canNext = [TGLoginSession hasSubmittableInput:self.codeText ?: @""
												  forStep:TGLoginStepCode
											   codeIsText:codeIsText
									   expectedCodeLength:self.session.expectedCodeLength
											  countryCode:nil] && !self.busy;
	content.busy = self.busy;

	NSInteger callState = self.session.callRequestState;
	BOOL counting = self.session.resendSeconds > 0;
	if (callState == TGLoginCodeCallRequesting)
		content.resendTitle = TGStr_Login_CallRequestState2();
	else if (callState == TGLoginCodeCallSent)
		content.resendTitle = TGStr_Login_CallRequestState3();
	else if (counting)
		content.resendTitle = [self countdownTitle];
	else
		content.resendTitle = self.session.nextCodeTypeTitle ?: TGStr_Login_SendCodeViaSms();
	content.canResend = !counting && callState == TGLoginCodeCallIdle && !self.busy;
	content.hasExtra = YES;
	content.extraTitle = TGStr_Login_HaveNotReceivedCodeInternal();
	return content;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	__weak TGLoginCodeViewController *weakSelf = self;
	[TGLoginService authenticationCodeInfoWithCompletion:^(TDAuthenticationCodeInfo *info, TDError *error) {
		TGLoginCodeViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		if (!error)
			[strongSelf applyCodeInfo:info];
		[strongSelf refreshScreen];
	}];
	completion(nil);
}

- (void)back {
	if (self.busy)
		return;
	[self.resendCountdown stop];
	self.resendCountdown = nil;
	[TGLoginService logOutWithCompletion:^(__unused TDOk *ok, TDError *error) {
		if (error)
			[self showMessage:TGStr_Login_StartOverFailedMessage()];
	}];
	if (self.onBack)
		self.onBack();
}

- (void)codeChanged:(NSString *)value {
	NSString *text = value ?: @"";
	self.codeText = self.session.codeIsText ? text : [TGLoginSession digitsOnly:text limit:self.session.expectedCodeLength];
	[self refreshScreen];
}

- (void)next {
	if (self.busy)
		return;
	NSString *text = self.codeText ?: @"";
	if (![TGLoginSession hasSubmittableInput:text
									 forStep:TGLoginStepCode
								  codeIsText:self.session.codeIsText
						  expectedCodeLength:self.session.expectedCodeLength
								 countryCode:nil])
		return;

	self.busy = YES;
	[self refreshScreen];
	NSString *code = self.session.codeIsText ? text : [TGLoginSession digitsOnly:text];
	__weak TGLoginCodeViewController *weakSelf = self;
	[TGLoginService sendCode:code completion:^(TDError *error, NSInteger retryAfterSeconds) {
		TGLoginCodeViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		strongSelf.busy = NO;
		if (error) {
			strongSelf.codeText = @"";
			[strongSelf refreshScreen];
			[strongSelf showMessage:[strongSelf messageForError:TGStr_Login_WrongCodeError() retryAfterSeconds:retryAfterSeconds]];
		} else {
			[strongSelf refreshScreen];
		}
	}];
}

- (void)resend {
	if (self.busy || self.session.resendSeconds > 0 || self.session.callRequestState == TGLoginCodeCallRequesting)
		return;
	if ([self nextCodeTypeIsCall])
		[self beginCallRequest];
	else
		[self beginSilentResend];
}

- (void)extra {
	if (self.busy)
		return;
	__weak TGLoginCodeViewController *weakSelf = self;
	[TGLoginService reportAuthenticationCodeMissingWithCompletion:^(__unused TDOk *ok, TDError *error) {
		TGLoginCodeViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		[strongSelf showMessage:error ? TGStr_Login_CodeMissingReportFailedMessage() : TGStr_Login_CodeMissingReportedMessage()];
	}];
}

#pragma mark - Codes and resends

- (void)applyCodeInfo:(TDAuthenticationCodeInfo *)info {
	TDAuthenticationCodeType *type = info.type;
	BOOL isWordCode = type.kind == TDAuthenticationCodeTypeKindAuthenticationCodeTypeSmsWord;
	BOOL isPhraseCode = type.kind == TDAuthenticationCodeTypeKindAuthenticationCodeTypeSmsPhrase;

	TGLoginCodeKind kind = [TGLoginSession codeKindForWord:isWordCode phrase:isPhraseCode];
	NSString *phone = self.session.savedPhoneNumber ?: @"";
	if (kind != TGLoginCodeKindNumeric) {
		[self.session applyCodeKind:kind];
		if (kind == TGLoginCodeKindPhrase)
			self.noticeText = TGStr_Login_EnterPhraseText(phone);
		else
			self.noticeText = TGStr_Login_EnterWordText(phone);
	} else if (self.session.codeIsText) {
		[self.session applyCodeKind:TGLoginCodeKindNumeric];
	}

	self.session.expectedCodeLength = [TGLoginSession codeLengthForReportedLength:TGAccountCodeLength(type)];

	NSString *description = TGAccountCodeDescription(type, info.phoneNumber);
	if (!self.session.codeIsText && description.length > 0)
		self.noticeText = description;

	self.nextCodeType = info.nextType;
	NSString *nextDescription = TGAccountNextTitle(info.nextType);
	if (nextDescription.length > 0)
		self.session.nextCodeTypeTitle = nextDescription;

	if (info.timeout > 0) {
		[self stopResendCountdown];
		[self.session beginCountdownForTimeout:info.timeout];
		[self startResendTimer];
	}
	[self refreshScreen];
}

- (BOOL)nextCodeTypeIsCall {
	switch (self.nextCodeType.kind) {
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeCall:
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeFlashCall:
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeMissedCall:
			return YES;
		default:
			return NO;
	}
}

- (void)beginSilentResend {
	__weak TGLoginCodeViewController *weakSelf = self;
	[TGLoginService resendAuthenticationCodeWithFailureMessage:nil completion:^(TDAuthenticationCodeInfo *info, TDError *error, NSInteger retryAfterSeconds) {
		TGLoginCodeViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		if (error) {
			[strongSelf showMessage:[strongSelf messageForError:TGStr_Login_ResendCodeFailedMessage() retryAfterSeconds:retryAfterSeconds]];
			if (retryAfterSeconds >= 0)
				[strongSelf startResendCountdownWithSeconds:retryAfterSeconds];
			return;
		}
		[strongSelf applyCodeInfo:info];
		[strongSelf startResendCountdownWithSeconds:60];
	}];
}

- (void)beginCallRequest {
	self.session.callRequestState = TGLoginCodeCallRequesting;
	[self refreshScreen];

	__weak TGLoginCodeViewController *weakSelf = self;
	[TGLoginService resendAuthenticationCodeWithFailureMessage:nil completion:^(TDAuthenticationCodeInfo *info, TDError *error, NSInteger retryAfterSeconds) {
		TGLoginCodeViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		if (error) {
			strongSelf.session.callRequestState = TGLoginCodeCallIdle;
			[strongSelf showMessage:[strongSelf messageForError:TGStr_Login_CallFailedMessage() retryAfterSeconds:retryAfterSeconds]];
			[strongSelf refreshScreen];
			return;
		}
		[strongSelf applyCodeInfo:info];
		strongSelf.session.callRequestState = TGLoginCodeCallSent;
		[strongSelf refreshScreen];
	}];
}

- (void)startResendCountdownWithSeconds:(NSInteger)seconds {
	[self stopResendCountdown];
	__weak TGLoginCodeViewController *weakSelf = self;
	TGResendCountdown *countdown = [[TGResendCountdown alloc] init];
	countdown.onTick = ^(NSInteger secondsRemaining) {
		TGLoginCodeViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		strongSelf.session.resendSeconds = secondsRemaining;
		[strongSelf refreshScreen];
	};
	countdown.onFinished = ^{
		TGLoginCodeViewController *strongSelf = weakSelf;
		if (strongSelf == nil || strongSelf.session.suppressResendButton)
			return;
		strongSelf.session.resendSeconds = 0;
		[strongSelf refreshScreen];
	};
	self.resendCountdown = countdown;
	self.session.resendSeconds = seconds;
	[countdown startWithSeconds:seconds];
}

- (void)startResendTimer {
	[self startResendCountdownWithSeconds:self.session.resendSeconds];
}

- (void)stopResendCountdown {
	[self.resendCountdown stop];
	self.resendCountdown = nil;
	self.session.resendSeconds = 0;
}

- (NSString *)countdownTitle {
	NSInteger seconds = self.session.resendSeconds;
	int minutes = (int)seconds / 60;
	int secondsPart = (int)seconds % 60;
	if ([self nextCodeTypeIsCall])
		return TGStr_Login_ResendCallCountdownFormat(minutes, secondsPart);
	return TGStr_Login_ResendCodeCountdownFormat(minutes, secondsPart);
}

#pragma mark - Errors

- (NSString *)messageForError:(NSString *)genericMessage retryAfterSeconds:(NSInteger)retryAfterSeconds {
	if (retryAfterSeconds < 0)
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
