#import "UGTableScreen.h"

const CGFloat UGTableFidelityUIKit = -1.0f;

UGTableFidelity UGTableFidelityMake(UGTableSeparatorStyle separator, UGTableAlignmentStyle alignment,
	UGTableLinkHighlightStyle linkHighlight, UGTableAppearStyle appear,
	CGFloat untitledHeaderHeight, CGFloat untitledFooterHeight, CGFloat rowHeight) {
	UGTableFidelity fidelity = {separator, alignment, linkHighlight, appear, untitledHeaderHeight, untitledFooterHeight, rowHeight};
	return fidelity;
}

@interface UGTableScreen ()
@property (nonatomic, copy, readwrite) NSString *title;
@property (nonatomic, copy, readwrite) NSString *copiedText;
@property (nonatomic, assign, readwrite) UGTableFidelity fidelity;
@property (nonatomic, strong) NSMutableArray *mutableSections;
@end

@implementation UGTableScreen

+ (instancetype)screenWithTitle:(NSString *)title copiedText:(NSString *)copiedText fidelity:(UGTableFidelity)fidelity {
	UGTableScreen *screen = [[self alloc] init];
	screen.title = title;
	screen.copiedText = copiedText;
	screen.fidelity = fidelity;
	screen.mutableSections = [NSMutableArray array];
	screen.bottomButtonEnabled = YES;
	return screen;
}

- (NSArray *)sections {
	return self.mutableSections;
}

- (void)addSection:(UGTableSection *)section {
	[self.mutableSections addObject:section];
}

- (void)finishRequestWithSuccess:(BOOL)success successPolicy:(UGTableRequestPolicy)successPolicy
	failurePolicy:(UGTableRequestPolicy)failurePolicy errorText:(NSString *)errorText {
	[self.owner screen:self requestFinishedWithPolicy:success ? successPolicy : failurePolicy errorText:errorText];
}

- (void)presentResultWithTitle:(NSString *)title message:(NSString *)message {
	[self.owner screen:self presentResultWithTitle:title message:message];
}

- (void)confirmWithTitle:(NSString *)title message:(NSString *)message button:(NSString *)button perform:(void (^)(void))perform {
	[self.owner screen:self confirmWithTitle:title message:message button:button perform:perform];
}

- (void)promptWithTitle:(NSString *)title message:(NSString *)message placeholder:(NSString *)placeholder keyboard:(UGTableKeyboard)keyboard initial:(NSString *)initial button:(NSString *)button perform:(void (^)(NSString *value))perform {
	[self.owner screen:self promptWithTitle:title message:message placeholder:placeholder keyboard:keyboard initial:initial button:button perform:perform];
}

- (void)openURL:(NSString *)url {
	[self.owner screen:self openURL:url];
}

- (void)pushController:(UIViewController *)controller {
	[self.owner screen:self pushController:controller];
}

@end
