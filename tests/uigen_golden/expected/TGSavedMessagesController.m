#import "TGSavedMessagesController.h"
#import "TGSavedMessagesContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGTableChatRowData.h"
#import "TGTableMessageRowData.h"

@interface TGSavedMessagesController ()

@property (nonatomic, strong) id<TGSavedMessagesBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGSavedMessagesController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGSavedMessagesBridge>)bridge {
	__block __weak TGSavedMessagesController *controller = nil;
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
	__weak TGSavedMessagesController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGSavedMessagesController *strongSelf = weakSelf;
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
	TGSavedMessagesContent *content = [self.bridge content];
	NSString *barTitle = [self.bridge barTitle];
	BOOL canLoadMoreMessages = [self.bridge canLoadMoreMessages];
	BOOL canLoadMoreTopics = [self.bridge canLoadMoreTopics];
	NSInteger reminderCount = [self.bridge reminderCount];
	NSInteger scopeIndex = [self.bridge scopeIndex];
	NSArray *scopeTitles = [self.bridge scopeTitles];
	NSString *screenTitle = [self.bridge screenTitle];
	BOOL showsMessageHits = [self.bridge showsMessageHits];
	BOOL showsMessageTail = [self.bridge showsMessageTail];
	BOOL showsReminders = [self.bridge showsReminders];
	BOOL showsStatus = [self.bridge showsStatus];
	BOOL showsTopicHits = [self.bridge showsTopicHits];
	BOOL showsTopics = [self.bridge showsTopics];
	__weak TGSavedMessagesController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorNone, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = barTitle;
	rightBarItem.action = ^{ [weakSelf.bridge barPressed]; [weakSelf refreshScreen]; };
	rightBarItem.bold = YES;
	screen.rightBarItems = @[ rightBarItem ];
	screen.searchPlaceholder = TGStr_Chat_SearchTagsPlaceholder();
	screen.searchChanged = ^(NSString *text) { [weakSelf.bridge searchChanged:text]; };
	screen.segmentedTitles = scopeTitles;
	screen.segmentedSelected = scopeIndex;
	screen.segmentedAction = ^(NSInteger value) { [weakSelf.bridge scopeSelected:value]; };
	screen.segmentedInBar = YES;
	screen.segmentedBarBackground = TGSegmentedBarBackgroundScope;
	screen.segmentedBarInset = 6;
	screen.segmentedStyle = TGSegmentedStyleScopePlates;
	screen.segmentedTouchDown = YES;
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	[section1 addRow:[TGTableRow actionRowWithIdentifier:@"section1_row1" title:TGStr_ScheduledMessages_RemindersCount((long)reminderCount) enabled:YES action:^{ [weakSelf.bridge showReminders]; [weakSelf refreshScreen]; }]];
	if (showsReminders) [screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:nil footer:nil];
	section2.hasMore = canLoadMoreTopics;
	section2.loadMoreAction = ^{ [weakSelf.bridge reloadTopics]; };
	section2.reorderAction = ^(NSInteger from, NSInteger to) { [weakSelf.bridge moveTopicFrom:from to:to]; };
	for (id<TGSavedMessagesItem> item in content.topics) {
	    [section2 addRow:[[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] height:73 data:[TGTableChatRowData dataWithRow:item.rowData]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] longPressedWith:^{ [weakSelf.bridge longPressItem:item]; }]];
	}
	if (showsTopics) [screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:TGStr_DialogList_TabTitle() footer:nil];
	for (id<TGSavedMessagesItem> item in content.topicHits) {
	    [section3 addRow:[[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"section3_%@", item.identifier] height:73 data:[TGTableChatRowData dataWithRow:item.rowData]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] longPressedWith:^{ [weakSelf.bridge longPressItem:item]; }]];
	}
	if (showsTopicHits) [screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"section4" header:TGStr_DialogList_SearchSectionMessages() footer:nil];
	section4.hasMore = canLoadMoreMessages;
	section4.loadMoreAction = ^{ [weakSelf.bridge loadMoreMessages]; };
	for (id<TGSavedMessagesItem> item in content.messageHits) {
	    [section4 addRow:[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section4_%@", item.identifier] title:item.title subtitle:item.subtitle action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	if (showsMessageHits) [screen addSection:section4];
	TGTableSection *section5 = [TGTableSection sectionWithIdentifier:@"section5" header:nil footer:nil];
	section5.hasMore = canLoadMoreMessages;
	section5.loadMoreAction = ^{ [weakSelf.bridge loadMoreMessages]; };
	if (showsMessageTail) [screen addSection:section5];
	TGTableSection *section6 = [TGTableSection sectionWithIdentifier:@"section6" header:nil footer:nil];
	for (id<TGSavedMessagesItem> item in content.statusRows) {
	    [section6 addRow:[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"section6_%@", item.identifier] height:(NSInteger)item.height data:[TGTableMessageRowData dataWithRow:item.rowData]]];
	}
	if (showsStatus) [screen addSection:section6];
	return screen;
}

@end
