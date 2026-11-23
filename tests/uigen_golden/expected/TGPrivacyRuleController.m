#import "TGPrivacyRuleController.h"
#import "TGPrivacyRuleContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGPrivacyRuleController ()

@property (nonatomic, strong) id<TGPrivacyRuleBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGPrivacyRuleController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGPrivacyRuleBridge>)bridge {
	__block __weak TGPrivacyRuleController *controller = nil;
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
	__weak TGPrivacyRuleController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGPrivacyRuleController *strongSelf = weakSelf;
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
	TGPrivacyRuleContent *content = [self.bridge content];
	NSString *screenTitle = [self.bridge screenTitle];
	BOOL showsExceptions = [self.bridge showsExceptions];
	NSString *valueFooter = [self.bridge valueFooter];
	__weak TGPrivacyRuleController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:TGStr_Privacy_WhoCanSeeThis() footer:valueFooter];
	for (id<TGPrivacyRuleItem> item in content.values) {
	    if (item.isCheck) [section1 addRow:[[[[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.identifier] title:item.title detail:nil copyable:NO] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleSystem detailLines:1 disclosed:NO] checkedWhen:item.selected]];
	}
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:TGStr_Privacy_Exceptions() footer:TGStr_Privacy_ExceptionsFooter()];
	for (id<TGPrivacyRuleItem> item in content.exceptions) {
	    if (item.isDisclosure) [section2 addRow:[[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO]];
	    if (item.isSwitch) [section2 addRow:[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] title:item.title on:item.value changed:^(BOOL on) { [weakSelf.bridge toggleItem:item on:on]; }]];
	}
	if (showsExceptions) [screen addSection:section2];
	return screen;
}

@end
