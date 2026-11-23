#import "TGForwardPickerController.h"
#import "TGForwardPickerContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGTableCategoryHeaderData.h"
#import "TGTableChatRowData.h"
#import "TGTableMessageRowData.h"

@interface TGForwardPickerController ()

@property (nonatomic, strong) id<TGForwardPickerBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGForwardPickerController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGForwardPickerBridge>)bridge {
	__block __weak TGForwardPickerController *controller = nil;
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
	__weak TGForwardPickerController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGForwardPickerController *strongSelf = weakSelf;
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
	TGForwardPickerContent *content = [self.bridge content];
	BOOL allowsMultiplePicks = [self.bridge allowsMultiplePicks];
	BOOL canFinish = [self.bridge canFinish];
	NSString *doneTitle = [self.bridge doneTitle];
	NSInteger modeIndex = [self.bridge modeIndex];
	NSArray *modeTitles = [self.bridge modeTitles];
	NSString *screenTitle = [self.bridge screenTitle];
	NSArray *sectionIndexTitles = [self.bridge sectionIndexTitles];
	__weak TGForwardPickerController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorNone, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *leftBarItem = [TGTableBarItem barItem];
	leftBarItem.title = TGStr_Common_Cancel();
	leftBarItem.action = ^{ [weakSelf.bridge cancelPressed]; [weakSelf refreshScreen]; };
	screen.leftBarItems = @[ leftBarItem ];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = doneTitle;
	rightBarItem.action = ^{ [weakSelf.bridge donePressed]; [weakSelf refreshScreen]; };
	rightBarItem.enabled = canFinish;
	rightBarItem.bold = YES;
	rightBarItem.hidden = !(allowsMultiplePicks);
	screen.rightBarItems = @[ rightBarItem ];
	screen.sectionIndexTitles = sectionIndexTitles;
	screen.searchPlaceholder = TGStr_Common_Search();
	screen.searchChanged = ^(NSString *text) { [weakSelf.bridge searchChanged:text]; };
	screen.segmentedTitles = modeTitles;
	screen.segmentedSelected = modeIndex;
	screen.segmentedAction = ^(NSInteger value) { [weakSelf.bridge selectMode:value]; };
	screen.segmentedInBar = YES;
	screen.segmentedAtBottom = YES;
	screen.segmentedBarBackground = TGSegmentedBarBackgroundPlate;
	screen.segmentedBarInset = 10;
	screen.segmentedStyle = TGSegmentedStyleButtonGroup;
	screen.segmentedTouchDown = YES;
	TGTableSection *listSection = nil;
	NSString *listTitle = nil;
	for (id<TGForwardPickerItem> item in content.rows) {
	    if (listSection == nil || ![item.sectionKey isEqualToString:listTitle]) {
	        listTitle = item.sectionKey;
	        listSection = [TGTableSection sectionWithIdentifier:listTitle header:nil footer:nil];
	        if (listTitle.length > 0) {
	            listSection.headerSlotData = [TGTableCategoryHeaderData dataWithTitle:item.sectionTitle first:item.sectionFirst quiet:NO];
	            listSection.headerSlotHeight = 25;
	        }
	        [screen addSection:listSection];
	    }
	    if (item.isEmpty) [listSection addRow:[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"row_%@", item.identifier] height:(NSInteger)item.height data:[TGTableMessageRowData dataWithRow:item.rowData]]];
	    if (item.isChat) [listSection addRow:[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"row_%@", item.identifier] height:(NSInteger)item.height data:[TGTableChatRowData dataWithRow:item.rowData]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	return screen;
}

@end
