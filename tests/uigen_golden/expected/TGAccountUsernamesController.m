#import "TGAccountUsernamesController.h"
#import "TGAccountUsernamesContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGAccountUsernamesController ()

@property (nonatomic, strong) id<TGAccountUsernamesBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGAccountUsernamesController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGAccountUsernamesBridge>)bridge {
	__block __weak TGAccountUsernamesController *controller = nil;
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
	__weak TGAccountUsernamesController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGAccountUsernamesController *strongSelf = weakSelf;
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
	TGAccountUsernamesContent *content = [self.bridge content];
	NSString *activeHeader = [self.bridge activeHeader];
	NSString *disabledHeader = [self.bridge disabledHeader];
	BOOL hasDisabled = [self.bridge hasDisabled];
	__weak TGAccountUsernamesController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Username_Title() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:activeHeader footer:TGStr_Username_SectionActiveFooter()];
	for (id<TGAccountUsernamesItem> item in content.active) {
	    [section1 addRow:[TGTableRow linkRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.username] title:item.title tone:TGTableRowToneNormal action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:disabledHeader footer:TGStr_Username_SectionDisabledFooter()];
	for (id<TGAccountUsernamesItem> item in content.disabled) {
	    [section2 addRow:[TGTableRow linkRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.username] title:item.title tone:TGTableRowToneNormal action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	if (hasDisabled) [screen addSection:section2];
	return screen;
}

@end
