#import "TGGroupMembersController.h"
#import "TGGroupMembersContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGGroupMembersController ()

@property (nonatomic, strong) id<TGGroupMembersBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGGroupMembersController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGGroupMembersBridge>)bridge {
	__block __weak TGGroupMembersController *controller = nil;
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
	__weak TGGroupMembersController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGGroupMembersController *strongSelf = weakSelf;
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
	TGGroupMembersContent *content = [self.bridge content];
	BOOL hasManageActions = [self.bridge hasManageActions];
	BOOL hasMoreMembers = [self.bridge hasMoreMembers];
	BOOL isLoading = [self.bridge isLoading];
	BOOL loadFailed = [self.bridge loadFailed];
	NSInteger mode = [self.bridge mode];
	NSArray *modeTitles = [self.bridge modeTitles];
	NSString *screenTitle = [self.bridge screenTitle];
	NSString *sectionCaption = [self.bridge sectionCaption];
	__weak TGGroupMembersController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_Media_LimitedAccessManage();
	rightBarItem.action = ^{ [weakSelf.bridge manageTapped]; [weakSelf refreshScreen]; };
	rightBarItem.bold = NO;
	rightBarItem.hidden = !(hasManageActions);
	screen.rightBarItems = @[ rightBarItem ];
	screen.segmentedTitles = modeTitles;
	screen.segmentedSelected = mode;
	screen.segmentedAction = ^(NSInteger value) { [weakSelf.bridge selectMode:value]; };
	screen.segmentedInBar = YES;
	screen.segmentedBarBackground = TGSegmentedBarBackgroundPlate;
	screen.segmentedBarInset = 8;
	screen.segmentedStyle = TGSegmentedStyleButtonGroup;
	screen.segmentedTouchDown = YES;
	screen.searchPlaceholder = TGStr_Common_Search();
	screen.searchChanged = ^(NSString *text) { [weakSelf.bridge searchChanged:text]; };
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:sectionCaption footer:nil];
	section1.loading = isLoading;
	section1.loadFailed = loadFailed;
	section1.loadingFooter = TGStr_Channel_NotificationLoading();
	section1.loadFailedFooter = TGStr_Group_Members_LoadFailed();
	section1.hasMore = hasMoreMembers;
	section1.loadMoreAction = ^{ [weakSelf.bridge loadMoreMembers]; };
	for (id<TGGroupMembersItem> item in content.members) {
	    if (item.online) [section1 addRow:[[[[TGTableRow avatarRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.avatarId] title:item.name subtitle:item.subtitle userId:item.avatarId action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] withDetailTone:TGTableRowToneAccent] withTrailingText:item.role] longPressedWith:^{ [weakSelf.bridge longPressItem:item]; }]];
	    if (item.offline) [section1 addRow:[[[TGTableRow avatarRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.avatarId] title:item.name subtitle:item.subtitle userId:item.avatarId action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] withTrailingText:item.role] longPressedWith:^{ [weakSelf.bridge longPressItem:item]; }]];
	    if (item.chatOnline) [section1 addRow:[[[[TGTableRow chatAvatarRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.avatarId] title:item.name subtitle:item.subtitle chatId:item.avatarId action:nil] withDetailTone:TGTableRowToneAccent] withTrailingText:item.role] longPressedWith:^{ [weakSelf.bridge longPressItem:item]; }]];
	    if (item.chatOffline) [section1 addRow:[[[TGTableRow chatAvatarRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.avatarId] title:item.name subtitle:item.subtitle chatId:item.avatarId action:nil] withTrailingText:item.role] longPressedWith:^{ [weakSelf.bridge longPressItem:item]; }]];
	    if (item.isRetry) [section1 addRow:[TGTableRow actionRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.avatarId] title:TGStr_Conversation_MessageDialogRetry() enabled:YES action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.isEmpty) [section1 addRow:[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.avatarId] title:item.emptyTitle subtitle:item.emptyHelp action:nil]];
	}
	[screen addSection:section1];
	return screen;
}

@end
