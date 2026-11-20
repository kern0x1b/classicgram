#import "TGPrivacyViewController.h"
#import "TGPasscodeDataSource.h"
#import "TGPasscodeText.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGPasscodeLock.h"
#import "TGSecurityStepViewController.h"

static TGSecurityStepViewController *TGPasscodeStep(NSString *title, NSString *caption, NSString *footer, BOOL simple) {
	TGSecurityStepViewController *step = [[TGSecurityStepViewController alloc] init];
	step.stepTitle = title;
	step.stepCaption = caption;
	step.placeholder = TGStr_PrivacySettings_Passcode();
	step.footerText = footer;
	step.secure = YES;
	step.numeric = simple;
	return step;
}

static BOOL TGPasscodeVerifyCurrentSubmit(TGSecurityStepViewController *sender, NSString *text) {
	NSTimeInterval remaining = [[TGPasscodeLock shared] lockoutRemainingSeconds];
	if (remaining > 0) {
		[sender refuseWithMessage:TGStr_EnterPasscode_TryAgainInSecondsFormat((int)ceil(remaining))];
		return NO;
	}
	if (![[TGPasscodeLock shared] attemptUnlock:text]) {
		[sender refuseWithMessage:TGStr_Passcode_ThatPasscodeIsWrong()];
		return NO;
	}
	return YES;
}

@interface TGPasscodeViewController ()
@property (nonatomic, strong) TGPasscodeDataSource *source;
@end

@implementation TGPasscodeViewController

- (instancetype)init {
	TGPasscodeDataSource *source = [[TGPasscodeDataSource alloc] init];
	source.passcodeSet = [[TGPasscodeLock shared] isSet];
	source.simple = [[TGPasscodeLock shared] isSimple];
	source.autoLockSeconds = [[TGPasscodeLock shared] autoLockSeconds];
	self = [super initWithBridge:source];
	if (!self)
		return nil;
	self.source = source;
	__weak typeof(self) weakSelf = self;
	source.onSetPasscodeLock = ^(BOOL on) {
		[weakSelf setPasscodeLockOn:on];
	};
	source.onSetSimplePasscode = ^(BOOL on) {
		[weakSelf setSimplePasscodeOn:on];
	};
	source.onSetAutoLockSeconds = ^(NSInteger seconds) {
		[weakSelf setAutoLockSeconds:seconds];
	};
	source.onChangePasscode = ^{
		[weakSelf changePasscode];
	};
	return self;
}

- (void)redraw {
	[self refreshScreen];
}

- (void)syncSource {
	self.source.passcodeSet = [[TGPasscodeLock shared] isSet];
	self.source.simple = [[TGPasscodeLock shared] isSimple];
	self.source.autoLockSeconds = [[TGPasscodeLock shared] autoLockSeconds];
}

- (void)setAutoLockSeconds:(NSInteger)seconds {
	[[TGPasscodeLock shared] setAutoLockSeconds:seconds];
	[self syncSource];
	[self redraw];
}

- (void)setPasscodeLockOn:(BOOL)on {
	[self redraw];
	if (on) {
		[self startSetPasscodeSimple:YES];
		return;
	}
	__weak typeof(self) weakSelf = self;
	[self startVerifyThen:^{
		[[TGPasscodeLock shared] removePasscode];
		[weakSelf syncSource];
	}];
}

- (void)setSimplePasscodeOn:(BOOL)wanted {
	[self redraw];
	__weak typeof(self) weakSelf = self;
	[self startVerifyThenChange:^{
		[weakSelf startSetPasscodeSimple:wanted];
	}];
}

- (void)changePasscode {
	BOOL simple = self.source.simple;
	__weak typeof(self) weakSelf = self;
	[self startVerifyThenChange:^{
		[weakSelf startSetPasscodeSimple:simple];
	}];
}

- (void)startVerifyThen:(dispatch_block_t)done {
	__weak typeof(self) weakSelf = self;
	NSString *title = TGStr_PrivacySettings_Passcode();
	NSString *caption = TGStr_EnterPasscode_EnterCurrentPasscode();
	NSString *footer = TGStr_Passcode_EnterCurrentPasscodeFooter();
	TGSecurityStepViewController *step = TGPasscodeStep(title, caption, footer, self.source.simple);
	step.actionTitle = TGStr_Common_Done();
	step.onSubmit = ^(TGSecurityStepViewController *sender, NSString *text) {
		if (!TGPasscodeVerifyCurrentSubmit(sender, text))
			return;
		if (done)
			done();
		TGPasscodeViewController *strongSelf = weakSelf;
		[strongSelf.navigationController popToViewController:strongSelf animated:YES];
		[strongSelf redraw];
	};
	[self.navigationController pushViewController:step animated:YES];
}

- (void)startVerifyThenChange:(dispatch_block_t)next {
	__weak typeof(self) weakSelf = self;
	NSString *title = TGStr_PrivacySettings_Passcode();
	NSString *caption = TGStr_EnterPasscode_EnterCurrentPasscode();
	NSString *footer = TGStr_Passcode_EnterCurrentPasscodeFooter();
	TGSecurityStepViewController *step = TGPasscodeStep(title, caption, footer, self.source.simple);
	step.onSubmit = ^(TGSecurityStepViewController *sender, NSString *text) {
		if (!TGPasscodeVerifyCurrentSubmit(sender, text))
			return;
		TGPasscodeViewController *strongSelf = weakSelf;
		[strongSelf.navigationController popToViewController:strongSelf animated:NO];
		if (next)
			next();
	};
	[self.navigationController pushViewController:step animated:YES];
}

- (void)startSetPasscodeSimple:(BOOL)simple {
	__weak typeof(self) weakSelf = self;
	NSString *title = TGStr_PrivacySettings_Passcode();
	NSString *footer = simple
		? TGStr_Passcode_EnterExactlyFourDigitsFooter()
		: TGStr_Passcode_EnterAtLeastFourCharactersFooter();
	TGSecurityStepViewController *step = TGPasscodeStep(title, nil, footer, simple);
	step.onSubmit = ^(TGSecurityStepViewController *sender, NSString *text) {
		NSString *refusal = TGPasscodeSetupRefusal(text, simple);
		if (refusal) {
			[sender refuseWithMessage:refusal];
			return;
		}
		[weakSelf askPasscodeAgain:text simple:simple];
	};
	[self.navigationController pushViewController:step animated:YES];
}

- (void)askPasscodeAgain:(NSString *)passcode simple:(BOOL)simple {
	__weak typeof(self) weakSelf = self;
	NSString *title = TGStr_EnterPasscode_RepeatNewPasscode();
	TGSecurityStepViewController *step = TGPasscodeStep(title, nil, nil, simple);
	step.actionTitle = TGStr_Common_Done();
	step.onSubmit = ^(TGSecurityStepViewController *sender, NSString *text) {
		if (![text isEqualToString:passcode]) {
			[sender refuseWithMessage:TGStr_PasscodeSettings_DoNotMatch()];
			return;
		}
		if (![[TGPasscodeLock shared] setPasscode:passcode simple:simple]) {
			[sender refuseWithMessage:TGStr_Passcode_TheKeychainWouldNotKeepThePasscode()];
			return;
		}
		TGPasscodeViewController *strongSelf = weakSelf;
		[strongSelf syncSource];
		[strongSelf.navigationController popToViewController:strongSelf animated:YES];
		[strongSelf redraw];
	};
	[self.navigationController pushViewController:step animated:YES];
}

@end
