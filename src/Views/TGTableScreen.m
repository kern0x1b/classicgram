#import "TGTableScreen.h"

const CGFloat TGTableFidelityUIKit = -1.0f;

TGTableFidelity TGTableFidelityMake(TGTableSeparatorStyle separator, TGTableAlignmentStyle alignment,
	TGTableLinkHighlightStyle linkHighlight, TGTableAppearStyle appear,
	CGFloat untitledHeaderHeight, CGFloat untitledFooterHeight, CGFloat rowHeight) {
	TGTableFidelity fidelity = {separator, alignment, linkHighlight, appear, untitledHeaderHeight, untitledFooterHeight, rowHeight};
	return fidelity;
}

@interface TGTableScreen ()
@property (nonatomic, copy, readwrite) NSString *title;
@property (nonatomic, copy, readwrite) NSString *copiedText;
@property (nonatomic, assign, readwrite) TGTableFidelity fidelity;
@property (nonatomic, strong) NSMutableArray *mutableSections;
@end

@implementation TGTableScreen

+ (instancetype)screenWithTitle:(NSString *)title copiedText:(NSString *)copiedText fidelity:(TGTableFidelity)fidelity {
	TGTableScreen *screen = [[self alloc] init];
	screen.title = title;
	screen.copiedText = copiedText;
	screen.fidelity = fidelity;
	screen.mutableSections = [NSMutableArray array];
	screen.leftBarEnabled = YES;
	screen.rightBarEnabled = YES;
	screen.bottomButtonEnabled = YES;
	return screen;
}

- (NSArray *)sections {
	return self.mutableSections;
}

- (void)addSection:(TGTableSection *)section {
	[self.mutableSections addObject:section];
}

- (void)finishRequestWithSuccess:(BOOL)success successPolicy:(TGTableRequestPolicy)successPolicy
	failurePolicy:(TGTableRequestPolicy)failurePolicy errorText:(NSString *)errorText {
	[self.owner screen:self requestFinishedWithPolicy:success ? successPolicy : failurePolicy errorText:errorText];
}

- (void)confirmWithTitle:(NSString *)title message:(NSString *)message button:(NSString *)button perform:(void (^)(void))perform {
	[self.owner screen:self confirmWithTitle:title message:message button:button perform:perform];
}

- (void)promptWithTitle:(NSString *)title message:(NSString *)message placeholder:(NSString *)placeholder keyboard:(TGTableKeyboard)keyboard initial:(NSString *)initial button:(NSString *)button perform:(void (^)(NSString *value))perform {
	[self.owner screen:self promptWithTitle:title message:message placeholder:placeholder keyboard:keyboard initial:initial button:button perform:perform];
}

- (void)openURL:(NSString *)url {
	[self.owner screen:self openURL:url];
}

- (void)pushController:(UIViewController *)controller {
	[self.owner screen:self pushController:controller];
}

@end
