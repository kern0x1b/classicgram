#import "TGFolderListController.h"
#import "TGFolderListContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGFolderListController ()

@property (nonatomic, strong) id<TGFolderListBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGFolderListController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGFolderListBridge>)bridge {
	__block __weak TGFolderListController *controller = nil;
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
	__weak TGFolderListController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGFolderListController *strongSelf = weakSelf;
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
	TGFolderListContent *content = [self.bridge content];
	BOOL hasRecommended = [self.bridge hasRecommended];
	NSString *listFooter = [self.bridge listFooter];
	__weak TGFolderListController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_ChatListFolderSettings_Title() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	screen.editable = YES;
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	section1.reorderAction = ^(NSInteger from, NSInteger to) { [weakSelf.bridge moveFrom:from to:to]; };
	for (id<TGFolderListItem> item in content.folders) {
	    if (item.isAll) [section1 addRow:[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.key] title:item.title detail:item.detail copyable:NO]];
	    if (item.isFolder) [section1 addRow:[[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.key] title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] removableWhen:YES title:TGStr_Common_Delete() action:^{ [weakSelf.bridge removeItem:item]; }]];
	}
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:nil footer:listFooter];
	for (id<TGFolderListItem> item in content.actions) {
	    if (item.isNewFolder) [section2 addRow:[TGTableRow actionRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.key] title:item.title enabled:YES action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.isTags) [section2 addRow:[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.key] title:item.title on:item.value changed:^(BOOL on) { [weakSelf.bridge toggleItem:item on:on]; }]];
	}
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:TGStr_ChatListFolder_RecommendedSectionTitle() footer:nil];
	for (id<TGFolderListItem> item in content.recommended) {
	    [section3 addRow:[[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section3_%@", item.key] title:item.title detail:item.detail copyable:NO] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	if (hasRecommended) [screen addSection:section3];
	return screen;
}

@end
