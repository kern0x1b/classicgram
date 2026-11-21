#import "TGProxyEditController.h"
#import "TGProxyEditContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGProxyEditController ()

@property (nonatomic, strong) id<TGProxyEditBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGProxyEditController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGProxyEditBridge>)bridge {
	__block __weak TGProxyEditController *controller = nil;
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
	__weak TGProxyEditController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGProxyEditController *strongSelf = weakSelf;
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
	TGProxyEditContent *content = [self.bridge content];
	NSString *fieldsFooter = [self.bridge fieldsFooter];
	NSString *screenTitle = [self.bridge screenTitle];
	BOOL showsPasteRow = [self.bridge showsPasteRow];
	__weak TGProxyEditController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_Common_Done();
	rightBarItem.action = ^{ [weakSelf.bridge save]; [weakSelf refreshScreen]; };
	rightBarItem.enabled = [self canSave];
	rightBarItem.bold = YES;
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:TGStr_SocksProxySetup_ProxyType() footer:nil];
	for (id<TGProxyEditItem> item in content.type) {
	    [section1 addRow:[[[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.identifier] title:item.title detail:item.detail copyable:NO] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] checkedWhen:item.checked]];
	}
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:TGStr_SocksProxySetup_Connection() footer:fieldsFooter];
	for (id<TGProxyEditItem> item in content.fields) {
	    [section2 addRow:[[[TGTableRow textRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] title:nil text:item.value placeholder:item.placeholder numeric:item.numeric secure:item.secure changed:^(NSString *text) { [weakSelf.bridge changeItem:item text:text]; }] withoutCorrection] focusingOnShowWhen:item.focused]];
	}
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:nil footer:TGStr_SocksProxySetup_PasteLinkFooter()];
	[section3 addRow:[TGTableRow actionRowWithIdentifier:@"paste" title:TGStr_SocksProxySetup_PasteFromClipboard() enabled:YES action:^{ [weakSelf.bridge pasteLink]; [weakSelf refreshScreen]; }]];
	if (showsPasteRow) [screen addSection:section3];
	return screen;
}

@end
