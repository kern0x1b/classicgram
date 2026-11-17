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
#import "TGAccountManager.h"
#import "TGBackspaceTextField.h"
#import "TGLoginToolbarButton.h"
#import <QuartzCore/QuartzCore.h>
#import "TGLoginViewControllerInternal.h"

@implementation TGLoginViewController (Navigation)

#pragma mark - navigation

- (void)installBackButton {
	if (self.backButton != nil) {
		[self.backButton setTitleShadowColor:self.currentStep == TGLoginStepRegistration ? tgRGBA(0x07080a, 0.35f) : tgRGBA(0x050608, 0.4f)
									forState:UIControlStateNormal];
		self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithCustomView:self.backButton];
		return;
	}

	UIButton *backButton =
		[self loginToolbarButtonWithTitle:TGStr_Common_Back()
									plate:@"BackButton_Login.png"
								  pressed:@"BackButton_Login_Pressed.png"
							  leftCapHalf:NO
								  leftCap:15
							 shadowColour:tgRGBA(0x050608, 0.4f)
							  paddingLeft:15
							 paddingRight:9
								 minWidth:0
								   isBack:YES];
	[backButton addTarget:self action:@selector(backTapped) forControlEvents:UIControlEventTouchUpInside];
	if (self.currentStep == TGLoginStepRegistration)
		[backButton setTitleShadowColor:tgRGBA(0x07080a, 0.35f) forState:UIControlStateNormal];
	self.backButton = backButton;

	self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithCustomView:backButton];
}

- (void)backTapped {
	if (self.busy)
		return;

	if (self.currentStep == TGLoginStepEmailCode) {
		[self showEmailStep];
		return;
	}

	if (self.currentStep == TGLoginStepNewPasswordHint) {
		[self showNewPasswordConfirmStep];
		return;
	}

	if (self.currentStep == TGLoginStepNewPasswordConfirm) {
		[self showNewPasswordStep];
		return;
	}

	if (self.currentStep == TGLoginStepNewPassword) {
		[self showRecoveryCodeStep];
		return;
	}

	if (self.currentStep == TGLoginStepRecoveryCode) {
		[self showPasswordStepWithHint:self.passwordHint recoveryEmailPattern:self.recoveryEmailPattern];
		return;
	}

	if (self.currentStep == TGLoginStepEmail) {
		[self showPhoneStep];
		return;
	}

	[self logOutAndReturnToPhoneStep];
}

- (void)logOutAndReturnToPhoneStep {
	__weak TGLoginViewController *weakSelf = self;
	[[TGClient shared] tdLogOutWithCompletion:^(__unused TDOk *ok, TDError *error) {
		TGLoginViewController *strongSelf = weakSelf;
		if (strongSelf == nil || !error)
			return;
		[strongSelf showLoginAlert:TGStr_Login_StartOverFailedMessage()];
	}];
	[self showPhoneStep];
}

- (void)startResendCountdown {
	[self startResendCountdownWithSeconds:60];
}

- (void)startResendCountdownWithSeconds:(NSInteger)seconds {
	[self stopResendCountdown];
	self.resendSeconds = seconds;
	self.callRequestState = 0;
	self.timeoutLabel.alpha = 1.0f;
	self.requestingCallLabel.alpha = 0.0f;
	self.callSentLabel.alpha = 0.0f;
	[self updateResendTitle];
	[self startResendTimer];
}

- (BOOL)nextCodeTypeIsCall {
	switch (self.nextCodeType.kind) {
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeCall:
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeFlashCall:
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeMissedCall:
			return YES;
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeSms:
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeSmsWord:
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeSmsPhrase:
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeFragment:
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeFirebaseAndroid:
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeFirebaseIos:
		case TDAuthenticationCodeTypeKindAuthenticationCodeTypeTelegramMessage:
		case TDAuthenticationCodeTypeKindUnknown:
			return NO;
	}
}

- (void)beginSilentResend {
	__weak TGLoginViewController *weakSelf = self;
	[TGLoginService resendAuthenticationCodeWithFailureMessage:nil completion:^(TDAuthenticationCodeInfo *info, TDError *error, NSInteger retryAfterSeconds) {
		TGLoginViewController *strongSelf = weakSelf;
		if (strongSelf == nil || strongSelf.currentStep != TGLoginStepCode)
			return;
		if (error) {
			[strongSelf showLoginAlert:[strongSelf loginErrorMessage:TGStr_Login_ResendCodeFailedMessage()
													  forRetryAfterSeconds:retryAfterSeconds]];
			if (retryAfterSeconds >= 0)
				[strongSelf startResendCountdownWithSeconds:retryAfterSeconds];
			return;
		}
		[strongSelf applyCodeInfo:info];
	}];
}

- (void)beginCallRequest {
	self.callRequestState = 1;
	self.requestingCallLabel.hidden = NO;
	self.requestingCallLabel.alpha = 0.0f;

	[UIView animateWithDuration:0.2 animations:^{
		self.timeoutLabel.alpha = 0.0f;
	}];
	[UIView animateWithDuration:0.2 delay:0.1 options:0 animations:^{
		self.requestingCallLabel.alpha = 1.0f;
	} completion:nil];

	__weak TGLoginViewController *weakSelf = self;
	[TGLoginService resendAuthenticationCodeWithFailureMessage:nil completion:^(TDAuthenticationCodeInfo *info, TDError *error, NSInteger retryAfterSeconds) {
		TGLoginViewController *strongSelf = weakSelf;
		if (strongSelf == nil || strongSelf.currentStep != TGLoginStepCode)
			return;
		if (error) {
			[strongSelf failCallRequestWithRetryAfterSeconds:retryAfterSeconds];
			return;
		}
		[strongSelf applyCodeInfo:info];
		[strongSelf finishCallRequest];
	}];
}

- (void)failCallRequestWithRetryAfterSeconds:(NSInteger)retryAfterSeconds {
	if (self.currentStep != TGLoginStepCode || self.callRequestState != 1)
		return;

	self.callRequestState = 0;
	[UIView animateWithDuration:0.2 animations:^{
		self.requestingCallLabel.alpha = 0.0f;
	} completion:^(BOOL finished) {
		self.requestingCallLabel.hidden = YES;
	}];

	[self updateResendTitle];
	[self showLoginAlert:[self loginErrorMessage:TGStr_Login_CallFailedMessage()
							 forRetryAfterSeconds:retryAfterSeconds]];
}

- (void)finishCallRequest {
	if (self.currentStep != TGLoginStepCode || self.callRequestState != 1)
		return;

	self.callRequestState = 2;
	self.callSentLabel.hidden = NO;
	self.callSentLabel.alpha = 0.0f;

	[UIView animateWithDuration:0.2 animations:^{
		self.requestingCallLabel.alpha = 0.0f;
	}];
	[UIView animateWithDuration:0.2 delay:0.1 options:0 animations:^{
		self.callSentLabel.alpha = 1.0f;
	} completion:nil];

	[self layoutInterface];
}

- (void)startResendTimer {
	__weak TGLoginViewController *weakSelf = self;
	TGResendCountdown *countdown = [[TGResendCountdown alloc] init];
	countdown.onTick = ^(NSInteger secondsRemaining) {
		TGLoginViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		strongSelf.resendSeconds = secondsRemaining;
		[strongSelf updateResendTitle];
	};
	countdown.onFinished = ^{
		TGLoginViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		if (strongSelf.currentStep == TGLoginStepCode && strongSelf.callRequestState == 0 && !strongSelf.suppressResendButton) {
			if ([strongSelf nextCodeTypeIsCall])
				[strongSelf beginCallRequest];
			else
				[strongSelf beginSilentResend];
		}
	};
	self.resendCountdown = countdown;
	[countdown startWithSeconds:self.resendSeconds];
}

- (void)stopResendCountdown {
	[self.resendCountdown stop];
	self.resendCountdown = nil;
	self.resendSeconds = 0;
}

- (void)updateResendTitle {
	if (self.resendSeconds > 0) {
		int minutes = (int)self.resendSeconds / 60;
		int seconds = (int)self.resendSeconds % 60;
		if (self.currentStep == TGLoginStepEmailCode)
			self.timeoutLabel.text = TGStr_Login_ResendEmailCountdownFormat(minutes, seconds);
		else if ([self nextCodeTypeIsCall])
			self.timeoutLabel.text = TGStr_Login_ResendCallCountdownFormat(minutes, seconds);
		else
			self.timeoutLabel.text = TGStr_Login_ResendCodeCountdownFormat(minutes, seconds);
		self.resendButton.enabled = NO;
	} else {
		self.resendButton.enabled = YES;
	}
	[self layoutInterface];
}

- (void)resendTapped {
	if (self.busy)
		return;

	__weak TGLoginViewController *weakSelf = self;

	if (self.resendSeconds > 0)
		return;

	if (self.currentStep == TGLoginStepEmailCode) {
		[self setBusy:YES];
		[[TGClient shared] tdResetAuthenticationEmailAddressWithCompletion:^(__unused TDOk *ok, TDError *error) {
			TGLoginViewController *strongSelf = weakSelf;
			if (strongSelf == nil)
				return;
			[strongSelf setBusy:NO];
			if (!error)
				[strongSelf showEmailStep];
			else
				[strongSelf showLoginAlert:TGStr_Login_EmailResetFailedMessage()];
		}];
		return;
	}

	if (self.currentStep != TGLoginStepCode)
		return;

	[TGLoginService resendAuthenticationCodeWithFailureMessage:nil completion:^(TDAuthenticationCodeInfo *info, TDError *error, NSInteger retryAfterSeconds) {
		TGLoginViewController *strongSelf = weakSelf;
		if (strongSelf == nil || strongSelf.currentStep != TGLoginStepCode)
			return;
		if (error) {
			[strongSelf showLoginAlert:[strongSelf loginErrorMessage:TGStr_Login_ResendCodeFailedMessage()
													  forRetryAfterSeconds:retryAfterSeconds]];
			if (retryAfterSeconds >= 0)
				[strongSelf startResendCountdownWithSeconds:retryAfterSeconds];
			return;
		}
		[strongSelf applyCodeInfo:info];
		[strongSelf startResendCountdown];
	}];
}

@end
