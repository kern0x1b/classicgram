#import "TGSecurityStepViewController.h"
#import "TGSecurityStepScreen.h"
#import "TGPrivacyViewControllerInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"

@interface TGSecurityStepViewController () <TGSecurityStepScreenSource>
@property (nonatomic, copy) NSString *enteredText;
@property (nonatomic, assign) BOOL busy;
@end

@implementation TGSecurityStepViewController

- (instancetype)init {
	__block __weak TGSecurityStepViewController *source = nil;
	self = [super initWithBuilder:^{ return TGSecurityStepScreenBuild(source); } style:TGSecurityStepScreenStyle()];
	if (self) {
		source = self;
		_actionTitle = TGStr_Common_Next();
		_secure = YES;
		_enteredText = @"";
	}
	return self;
}

- (BOOL)hasSkip {
	return self.skipTitle.length > 0;
}

- (BOOL)hasCancel {
	return self.onCancel != nil;
}

- (NSString *)text {
	NSString *text = self.enteredText ?: @"";
	if (self.secure)
		return text;
	return [text stringByTrimmingCharactersInSet:
			[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

- (void)setBusy:(BOOL)busy {
	_busy = busy;
	if (busy)
		[self.tableView endEditing:YES];
	[self refreshScreen];
	if (!busy)
		[self focusRequestedField];
}

- (void)refuseWithMessage:(NSString *)message {
	[self setBusy:NO];
	TGPrivacyComplain(message);
}

- (void)submit {
	if (self.busy)
		return;
	if (self.onSubmit)
		self.onSubmit(self, [self text]);
}

- (void)skip {
	if (self.busy)
		return;
	if (self.onSkip)
		self.onSkip();
}

- (void)cancelPressed {
	if (self.busy)
		return;
	if (self.onCancel)
		self.onCancel();
}

@end
