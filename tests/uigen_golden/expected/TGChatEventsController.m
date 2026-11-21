#import "TGChatEventsController.h"
#import "TGChatEventsContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGTableCategoryHeaderData.h"
#import "TGTableEventRowData.h"
#import "TGTableMessageRowData.h"

@interface TGChatEventsController ()

@property (nonatomic, strong) id<TGChatEventsBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGChatEventsController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGChatEventsBridge>)bridge {
	__block __weak TGChatEventsController *controller = nil;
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
	__weak TGChatEventsController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGChatEventsController *strongSelf = weakSelf;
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
	TGChatEventsContent *content = [self.bridge content];
	NSString *filterTitle = [self.bridge filterTitle];
	BOOL hasMore = [self.bridge hasMore];
	NSString *screenTitle = [self.bridge screenTitle];
	__weak TGChatEventsController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorNone, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = filterTitle;
	rightBarItem.action = ^{ [weakSelf.bridge filterPressed]; [weakSelf refreshScreen]; };
	rightBarItem.bold = NO;
	screen.rightBarItems = @[ rightBarItem ];
	screen.searchPlaceholder = TGStr_Common_Search();
	screen.searchChanged = ^(NSString *text) { [weakSelf.bridge searchChanged:text]; };
	screen.searchSubmitted = ^{ [weakSelf.bridge searchSubmitted]; [weakSelf refreshScreen]; };
	TGTableSection *listSection = nil;
	NSString *listTitle = nil;
	for (id<TGChatEventsItem> item in content.rows) {
	    if (listSection == nil || ![item.sectionTitle isEqualToString:listTitle]) {
	        listTitle = item.sectionTitle;
	        listSection = [TGTableSection sectionWithIdentifier:listTitle header:nil footer:nil];
	        if (listTitle.length > 0) {
	            listSection.headerSlotData = [TGTableCategoryHeaderData dataWithTitle:item.sectionTitle first:item.isFirst quiet:YES];
	            listSection.headerSlotHeight = 26;
	        }
	        [screen addSection:listSection];
	    }
	    if (item.isSpam) [listSection addRow:[TGTableRow actionRowWithIdentifier:[NSString stringWithFormat:@"row_%@", item.identifier] title:item.title enabled:YES action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.isEvent) [listSection addRow:[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"row_%@", item.identifier] height:(NSInteger)item.height data:[TGTableEventRowData dataWithTitle:item.title body:item.body date:item.date initials:item.initials colourId:item.colourId selectable:YES]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.isPlainEvent) [listSection addRow:[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"row_%@", item.identifier] height:(NSInteger)item.height data:[TGTableEventRowData dataWithTitle:item.title body:item.body date:item.date initials:item.initials colourId:item.colourId selectable:NO]]];
	    if (item.isStatus) [listSection addRow:[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"row_%@", item.identifier] height:(NSInteger)item.height data:[TGTableMessageRowData dataWithTitle:item.title text:item.statusText]]];
	    if (item.isRetry) [listSection addRow:[TGTableRow actionRowWithIdentifier:[NSString stringWithFormat:@"row_%@", item.identifier] title:TGStr_Common_Retry() enabled:YES action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	if (listSection != nil) {
	    listSection.hasMore = hasMore;
	    listSection.loadMoreAction = ^{ [weakSelf.bridge loadNextPage]; };
	}
	return screen;
}

@end
