#import "TGContactsController.h"
#import "TGContactsContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGContactActionData.h"
#import "TGContactBannerData.h"
#import "TGContactDividerData.h"
#import "TGContactRowData.h"

@interface TGContactsController ()

@property (nonatomic, strong) id<TGContactsBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGContactsController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGContactsBridge>)bridge {
	__block __weak TGContactsController *controller = nil;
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
	__weak TGContactsController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGContactsController *strongSelf = weakSelf;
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
	TGContactsContent *content = [self.bridge content];
	NSString *bannerTitle = [self.bridge bannerTitle];
	BOOL hasBanner = [self.bridge hasBanner];
	BOOL hasLeadingSections = [self.bridge hasLeadingSections];
	NSArray *indexTitles = [self.bridge indexTitles];
	BOOL showsActions = [self.bridge showsActions];
	BOOL showsLink = [self.bridge showsLink];
	BOOL showsSort = [self.bridge showsSort];
	__weak TGContactsController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Contacts_Title() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorNone, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *leftBarItem = [TGTableBarItem barItem];
	leftBarItem.title = TGStr_Contacts_Sort();
	leftBarItem.action = ^{ [weakSelf.bridge sortTapped]; [weakSelf refreshScreen]; };
	leftBarItem.hidden = !(showsSort);
	screen.leftBarItems = @[ leftBarItem ];
	screen.refreshAction = ^{ [weakSelf.bridge reloadContacts]; [weakSelf refreshScreen]; };
	screen.sectionIndexTitles = indexTitles;
	screen.searchPlaceholder = TGStr_Common_Search();
	screen.searchChanged = ^(NSString *text) { [weakSelf.bridge searchChanged:text]; };
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	[section1 addRow:[[TGTableRow componentRowWithIdentifier:@"section1_row1" height:40 data:[TGContactBannerData dataWithTitle:bannerTitle]] tappedWith:^{ [weakSelf.bridge bannerPressed]; [weakSelf refreshScreen]; }]];
	if (hasBanner) [screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:nil footer:nil];
	[section2 addRow:[[TGTableRow componentRowWithIdentifier:@"section2_row1" height:44 data:[TGContactActionData inviteData]] tappedWith:^{ [weakSelf.bridge inviteFriendsTapped]; [weakSelf refreshScreen]; }]];
	[section2 addRow:[[TGTableRow componentRowWithIdentifier:@"section2_row2" height:44 data:[TGContactActionData newGroupData]] tappedWith:^{ [weakSelf.bridge newGroupTapped]; [weakSelf refreshScreen]; }]];
	[section2 addRow:[[TGTableRow componentRowWithIdentifier:@"section2_row3" height:44 data:[TGContactActionData newChannelData]] tappedWith:^{ [weakSelf.bridge newChannelTapped]; [weakSelf refreshScreen]; }]];
	if (showsLink) [section2 addRow:[[TGTableRow componentRowWithIdentifier:@"section2_row4" height:44 data:[TGContactActionData linkData]] tappedWith:^{ [weakSelf.bridge contactLinkTapped]; [weakSelf refreshScreen]; }]];
	if (showsActions) [screen addSection:section2];
	TGTableSection *listSection = nil;
	NSString *listTitle = nil;
	for (id<TGContactsItem> item in content.contacts) {
	    if (listSection == nil || ![item.sectionTitle isEqualToString:listTitle]) {
	        listTitle = item.sectionTitle;
	        listSection = [TGTableSection sectionWithIdentifier:listTitle header:nil footer:nil];
	        if (listTitle.length > 0) {
	            listSection.headerSlotData = [TGContactDividerData dataWithTitle:item.sectionTitle groupIndex:item.groupIndex leading:hasLeadingSections];
	            listSection.headerSlotHeight = 25;
	        }
	        [screen addSection:listSection];
	    }
	    [listSection addRow:[[[[[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"row_%lld", (long long)item.userId] height:51 data:[TGContactRowData dataWithRow:item.rowData]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] displayedWith:^{ [weakSelf.bridge displayItem:item]; }] endDisplayedWith:^{ [weakSelf.bridge endDisplayItem:item]; }] removableWhen:item.canDelete title:TGStr_Common_Delete() action:^{ [weakSelf.bridge removeItem:item]; }] longPressedWith:^{ [weakSelf.bridge longPressItem:item]; }]];
	}
	return screen;
}

@end
