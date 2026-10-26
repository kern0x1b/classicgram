#import "TGPasscodeDataSource.h"
#import "TGActionSheet.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGPasscodeLock.h"
#import "TGPasscodeText.h"
#import "TGSecurityStepViewController.h"
#import "TGTableScreenController.h"

static const NSInteger kTGPasscodeAutoLockSheetTag = 90;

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

@interface TGPasscodeDataSource () <UIActionSheetDelegate>
@end

@implementation TGPasscodeDataSource

- (BOOL)isPasscodeSet {
	return [[TGPasscodeLock shared] isSet];
}

- (BOOL)isSimplePasscode {
	return [[TGPasscodeLock shared] isSimple];
}

- (NSString *)autoLockTitle {
	return TGPasscodeAutoLockTitle([[TGPasscodeLock shared] autoLockSeconds]);
}

- (void)setPasscodeLockOn:(BOOL)on {
	[self redraw];
	if (on) {
		[self startSetPasscodeSimple:YES];
		return;
	}
	[self startVerifyThen:^{
		[[TGPasscodeLock shared] removePasscode];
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
	BOOL simple = [self isSimplePasscode];
	__weak typeof(self) weakSelf = self;
	[self startVerifyThenChange:^{
		[weakSelf startSetPasscodeSimple:simple];
	}];
}

- (void)chooseAutoLock {
	NSInteger current = [[TGPasscodeLock shared] autoLockSeconds];
	NSMutableArray *titles = [NSMutableArray array];
	for (NSNumber *option in TGPasscodeAutoLockOptions())
		[titles addObject:TGPasscodeAutoLockPickerTitle([option integerValue], current)];
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGStr_PasscodeSettings_AutoLock()
					  delegate:self
				   otherTitles:titles
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = kTGPasscodeAutoLockSheetTag;
	UIView *view = self.controller.navigationController.view;
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(view.bounds), CGRectGetMidY(view.bounds), 1, 1) inView:view];
}

- (void)actionSheet:(UIActionSheet *)sheet clickedButtonAtIndex:(NSInteger)index {
	if (sheet.tag != kTGPasscodeAutoLockSheetTag || index == sheet.cancelButtonIndex)
		return;
	NSArray *options = TGPasscodeAutoLockOptions();
	if (index < 0 || index >= (NSInteger)options.count)
		return;
	[[TGPasscodeLock shared] setAutoLockSeconds:[[options objectAtIndex:index] integerValue]];
	[self redraw];
}

- (void)redraw {
	[self.controller refreshScreen];
}

- (void)startVerifyThen:(dispatch_block_t)done {
	__weak typeof(self) weakSelf = self;
	NSString *title = TGStr_PrivacySettings_Passcode();
	NSString *caption = TGStr_EnterPasscode_EnterCurrentPasscode();
	NSString *footer = TGStr_Passcode_EnterCurrentPasscodeFooter();
	TGSecurityStepViewController *step = TGPasscodeStep(title, caption, footer, [self isSimplePasscode]);
	step.actionTitle = TGStr_Common_Done();
	step.onSubmit = ^(TGSecurityStepViewController *sender, NSString *text) {
		if (!TGPasscodeVerifyCurrentSubmit(sender, text))
			return;
		if (done)
			done();
		TGTableScreenController *controller = weakSelf.controller;
		[controller.navigationController popToViewController:controller animated:YES];
		[weakSelf redraw];
	};
	[self.controller.navigationController pushViewController:step animated:YES];
}

- (void)startVerifyThenChange:(dispatch_block_t)next {
	__weak typeof(self) weakSelf = self;
	NSString *title = TGStr_PrivacySettings_Passcode();
	NSString *caption = TGStr_EnterPasscode_EnterCurrentPasscode();
	NSString *footer = TGStr_Passcode_EnterCurrentPasscodeFooter();
	TGSecurityStepViewController *step = TGPasscodeStep(title, caption, footer, [self isSimplePasscode]);
	step.onSubmit = ^(TGSecurityStepViewController *sender, NSString *text) {
		if (!TGPasscodeVerifyCurrentSubmit(sender, text))
			return;
		TGTableScreenController *controller = weakSelf.controller;
		[controller.navigationController popToViewController:controller animated:NO];
		if (next)
			next();
	};
	[self.controller.navigationController pushViewController:step animated:YES];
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
	[self.controller.navigationController pushViewController:step animated:YES];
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
		TGTableScreenController *controller = weakSelf.controller;
		[controller.navigationController popToViewController:controller animated:YES];
		[weakSelf redraw];
	};
	[self.controller.navigationController pushViewController:step animated:YES];
}

@end
