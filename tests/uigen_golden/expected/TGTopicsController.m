#import "TGTopicsController.h"
#import "TGTopicsContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGTopicRowData.h"

@interface TGTopicsController ()

@property (nonatomic, strong) id<TGTopicsBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGTopicsController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGTopicsBridge>)bridge {
	__block __weak TGTopicsController *controller = nil;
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
	__weak TGTopicsController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGTopicsController *strongSelf = weakSelf;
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
	TGTopicsContent *content = [self.bridge content];
	BOOL hasMoreTopics = [self.bridge hasMoreTopics];
	BOOL isReordering = [self.bridge isReordering];
	NSString *screenTitle = [self.bridge screenTitle];
	BOOL showsNewTopicButton = [self.bridge showsNewTopicButton];
	BOOL showsPinnedSection = [self.bridge showsPinnedSection];
	__weak TGTopicsController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorNone, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem1 = [TGTableBarItem barItem];
	rightBarItem1.title = TGStr_ChatList_ContextMenuBadgeNew();
	rightBarItem1.action = ^{ [weakSelf.bridge newTopicPressed]; [weakSelf refreshScreen]; };
	rightBarItem1.bold = NO;
	rightBarItem1.hidden = !(showsNewTopicButton);
	TGTableBarItem *rightBarItem2 = [TGTableBarItem barItem];
	rightBarItem2.title = TGStr_Common_Done();
	rightBarItem2.action = ^{ [weakSelf.bridge finishReordering]; [weakSelf refreshScreen]; };
	rightBarItem2.bold = YES;
	rightBarItem2.hidden = !(isReordering);
	screen.rightBarItems = @[ rightBarItem1, rightBarItem2 ];
	screen.editable = YES;
	screen.editableLeft = YES;
	screen.refreshAction = ^{ [weakSelf.bridge reloadTopics]; [weakSelf refreshScreen]; };
	screen.searchPlaceholder = TGStr_Common_Search();
	screen.searchChanged = ^(NSString *text) { [weakSelf.bridge searchChanged:text]; };
	screen.searchSubmitted = ^{ [weakSelf.bridge searchSubmitted]; [weakSelf refreshScreen]; };
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	section1.reorderAction = ^(NSInteger from, NSInteger to) { [weakSelf.bridge moveFrom:from to:to]; };
	for (id<TGTopicsItem> item in content.pinned) {
	    [section1 addRow:[[[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.identifier] height:73 data:[TGTopicRowData dataForTopic:item.topic avatar:item.avatar]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] removableWhen:item.canDelete title:TGStr_Common_Delete() action:^{ [weakSelf.bridge removeItem:item]; }] longPressedWith:^{ [weakSelf.bridge longPressItem:item]; }]];
	}
	if (showsPinnedSection) [screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:nil footer:nil];
	section2.hasMore = hasMoreTopics;
	section2.loadMoreAction = ^{ [weakSelf.bridge loadMoreTopics]; };
	for (id<TGTopicsItem> item in content.topics) {
	    [section2 addRow:[[[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] height:73 data:[TGTopicRowData dataForTopic:item.topic avatar:item.avatar]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] removableWhen:item.canDelete title:TGStr_Common_Delete() action:^{ [weakSelf.bridge removeItem:item]; }] longPressedWith:^{ [weakSelf.bridge longPressItem:item]; }]];
	}
	[screen addSection:section2];
	return screen;
}

@end
