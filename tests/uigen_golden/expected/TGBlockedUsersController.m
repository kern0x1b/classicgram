#import "TGBlockedUsersController.h"
#import "TGBlockedUsersContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGBlockedUsersController ()

@property (nonatomic, strong) id<TGBlockedUsersBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGBlockedUsersController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGBlockedUsersBridge>)bridge {
	__block __weak TGBlockedUsersController *controller = nil;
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
	__weak TGBlockedUsersController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGBlockedUsersController *strongSelf = weakSelf;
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
	TGBlockedUsersContent *content = [self.bridge content];
	BOOL canLoadMore = [self.bridge canLoadMore];
	BOOL isLoading = [self.bridge isLoading];
	BOOL loadFailedNotice = [self.bridge loadFailedNotice];
	__weak TGBlockedUsersController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Settings_BlockedUsers() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_Common_Add();
	rightBarItem.action = ^{ [weakSelf.bridge addSender]; [weakSelf refreshScreen]; };
	rightBarItem.bold = NO;
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:TGStr_BlockedUsers_SwipeToUnblockFooter()];
	section1.loading = isLoading;
	section1.loadFailed = loadFailedNotice;
	section1.loadingFooter = TGStr_Channel_NotificationLoading();
	section1.loadFailedFooter = TGStr_BlockedUsers_LoadFailed();
	section1.emptyFooter = TGStr_BlockedUsers_EmptyFooter();
	section1.hasMore = canLoadMore;
	section1.loadMoreAction = ^{ [weakSelf.bridge loadMoreSenders]; };
	section1.removeAction = ^(NSInteger value) { [weakSelf.bridge unblockSenderAt:value]; };
	section1.removeTitle = TGStr_BlockedUsers_Unblock();
	for (id<TGBlockedUsersItem> item in content.senders) {
	    [section1 addRow:[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section1_%lld", (long long)item.senderId] title:item.title subtitle:item.detail action:nil] styledWithTitleStyle:TGTableTextStyleBold17 detailStyle:TGTableTextStyleSystem detailLines:1 disclosed:NO]];
	}
	[screen addSection:section1];
	return screen;
}

@end
