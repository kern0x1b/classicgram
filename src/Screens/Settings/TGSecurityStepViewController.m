#import "TGSecurityStepViewController.h"
#import "TGSecurityStepContent.h"
#import "TGPrivacyViewControllerInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"

@interface TGSecurityStepViewController () <TGSecurityStepBridge>
@property (nonatomic, copy) NSString *enteredText;
@property (nonatomic, assign) BOOL busy;
@end

@implementation TGSecurityStepViewController

- (instancetype)init {
	self = [super init];
	if (self) {
		_actionTitle = TGStr_Common_Next();
		_secure = YES;
		_enteredText = @"";
		self.bridge = self;
	}
	return self;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	completion(nil);
}

- (BOOL)hasSkip {
	return self.skipTitle.length > 0;
}

- (BOOL)hasCancel {
	return self.onCancel != nil;
}

- (TGSecurityStepContent *)content {
	TGSecurityStepContent *content = [[TGSecurityStepContent alloc] init];
	content.stepTitle = self.stepTitle;
	content.stepCaption = self.stepCaption;
	content.footerText = self.footerText;
	content.placeholder = self.placeholder;
	content.actionTitle = self.actionTitle;
	content.skipTitle = self.skipTitle;
	content.hasSkip = self.hasSkip;
	content.hasCancel = self.hasCancel;
	content.busy = self.busy;
	content.secure = self.secure;
	content.numeric = self.numeric;
	content.email = self.email;
	content.enteredText = self.enteredText;
	return content;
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
