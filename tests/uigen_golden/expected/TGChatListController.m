#import "TGChatListController.h"
#import "TGChatListContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGChatListRowData.h"

@interface TGChatListController ()

@property (nonatomic, strong) id<TGChatListBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGChatListController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGChatListBridge>)bridge {
	__block __weak TGChatListController *controller = nil;
	self = [super initWithBuilder:^{ return [controller buildScreen]; } style:TGTableStylePlain];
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
	__weak TGChatListController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGChatListController *strongSelf = weakSelf;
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
	TGChatListContent *content = [self.bridge content];
	BOOL canReorderPinned = [self.bridge canReorderPinned];
	BOOL hasChats = [self.bridge hasChats];
	BOOL hasHeaders = [self.bridge hasHeaders];
	BOOL hasPinned = [self.bridge hasPinned];
	BOOL hasSearch = [self.bridge hasSearch];
	NSString *screenTitle = [self.bridge screenTitle];
	__weak TGChatListController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorNone, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"headers" header:nil footer:nil];
	[section1 overrideUntitledHeaderHeight:0];
	[section1 overrideUntitledFooterHeight:0];
	for (id<TGChatListItem> item in content.rows) {
	    if (item.isHeader) [section1 addRow:[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"headers_%@", item.identifier] height:73 data:[TGChatListRowData dataWithModel:item.data]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	if (hasHeaders) [screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"pinned" header:nil footer:nil];
	[section2 overrideUntitledHeaderHeight:0];
	[section2 overrideUntitledFooterHeight:0];
	for (id<TGChatListItem> item in content.rows) {
	    if (item.isPinned) [section2 addRow:[[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"pinned_%@", item.identifier] height:73 data:[TGChatListRowData dataWithModel:item.data]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] removableWhen:item.canRemove title:item.removeTitle action:^{ [weakSelf.bridge removeItem:item]; }]];
	}
	if (hasPinned) [screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"pinnedReorder" header:nil footer:nil];
	[section3 overrideUntitledHeaderHeight:0];
	[section3 overrideUntitledFooterHeight:0];
	section3.reorderAction = ^(NSInteger from, NSInteger to) { [weakSelf.bridge movePinned:from to:to]; };
	for (id<TGChatListItem> item in content.rows) {
	    if (item.isPinned) [section3 addRow:[[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"pinnedReorder_%@", item.identifier] height:73 data:[TGChatListRowData dataWithModel:item.data]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] removableWhen:item.canRemove title:item.removeTitle action:^{ [weakSelf.bridge removeItem:item]; }]];
	}
	if (canReorderPinned) [screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"chats" header:nil footer:nil];
	[section4 overrideUntitledHeaderHeight:0];
	[section4 overrideUntitledFooterHeight:0];
	for (id<TGChatListItem> item in content.rows) {
	    if (item.isChat) [section4 addRow:[[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"chats_%@", item.identifier] height:73 data:[TGChatListRowData dataWithModel:item.data]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] removableWhen:item.canRemove title:item.removeTitle action:^{ [weakSelf.bridge removeItem:item]; }]];
	}
	if (hasChats) [screen addSection:section4];
	TGTableSection *section5 = [TGTableSection sectionWithIdentifier:@"search" header:nil footer:nil];
	[section5 overrideUntitledHeaderHeight:0];
	[section5 overrideUntitledFooterHeight:0];
	for (id<TGChatListItem> item in content.rows) {
	    if (item.isSearch) [section5 addRow:[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"search_%@", item.identifier] height:73 data:[TGChatListRowData dataWithModel:item.data]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	if (hasSearch) [screen addSection:section5];
	return screen;
}

@end
