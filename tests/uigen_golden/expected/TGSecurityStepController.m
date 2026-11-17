#import "TGSecurityStepController.h"
#import "TGSecurityStepContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGSecurityStepController ()

@property (nonatomic, strong) id<TGSecurityStepBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGSecurityStepController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGSecurityStepBridge>)bridge {
	__block __weak TGSecurityStepController *controller = nil;
	self = [super initWithBuilder:^{ return [controller buildScreen]; } style:TGTableStyleGrouped];
	if (!self)
		return nil;
	controller = self;
	self.ownedBridge = bridge;
	self.bridge = bridge;
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	if (self.bridge == nil)
		[NSException raise:NSInternalInconsistencyException format:@"%@ has no bridge: pass one to initWithBridge:, or set bridge in init", NSStringFromClass([self class])];
	[self loadContent];
}

- (BOOL)canSave {
	return !self.saving && self.loaded && !self.loadFailed;
}

- (void)loadContent {
	__weak TGSecurityStepController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGSecurityStepController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error != nil) {
			strongSelf.loadFailed = YES;
			[strongSelf refreshScreen];
			return;
		}
		strongSelf.loaded = YES;
		[strongSelf refreshScreen];
	}];
}

- (TGTableScreen *)buildScreen {
	TGSecurityStepContent *content = [self.bridge content];
	__weak TGSecurityStepController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:content.stepTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *leftBarItem = [TGTableBarItem barItem];
	leftBarItem.title = TGStr_Common_Cancel();
	leftBarItem.action = ^{ [weakSelf.bridge cancelPressed]; [weakSelf refreshScreen]; };
	leftBarItem.hidden = !(content.hasCancel);
	screen.leftBarItems = @[ leftBarItem ];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = content.actionTitle;
	rightBarItem.action = ^{ [weakSelf.bridge submit]; [weakSelf refreshScreen]; };
	rightBarItem.bold = YES;
	rightBarItem.busy = content.busy;
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:content.stepCaption footer:content.footerText];
	[section1 addRow:[[[[[[[TGTableRow textRowWithIdentifier:@"section1_row1" title:nil text:content.enteredText placeholder:content.placeholder numeric:content.numeric secure:content.secure changed:^(NSString *text) { [weakSelf.bridge setEnteredText:text]; }] emailKeyboardWhen:content.email] disabledWhen:content.busy] withoutCorrection] fillingRow] focusingOnShow] submittingWith:^{ [weakSelf.bridge submit]; [weakSelf refreshScreen]; }]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:nil footer:nil];
	[section2 addRow:[TGTableRow actionRowWithIdentifier:@"section2_row1" title:content.skipTitle enabled:YES action:^{ [weakSelf.bridge skip]; [weakSelf refreshScreen]; }]];
	if (content.hasSkip) [screen addSection:section2];
	return screen;
}

@end
