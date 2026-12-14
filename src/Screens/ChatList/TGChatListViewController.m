#import "TGClient+ChatManagement.h"
#import "TGNotificationCatalog.h"
#import "TGClient+ChatStore.h"
#import "TGSearchBarPin.h"
#import "TGFriendlyError.h"
#import "TGClient+ChatState.h"
#import "TGChatDerivation.h"
#import "TGChatListViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "RootViewController.h"
#import "TGClient+Account.h"
#import "TGClient+ChatList.h"
#import "TGClient+Stories.h"
#import "TGStoryService.h"
#import "TGStoryDerivation.h"
#import "TGClient+Sessions.h"
#import "TGClient+TDSenders.h"
#import "TGClient+Contacts.h"
#import "TGContactsService.h"
#import "TGFolderService.h"
#import "TGSessionsService.h"
#import "TDLib.h"
#import "TGClient+Network.h"
#import "TGClient+SecretChats.h"
#import "TGAccountManager.h"
#import "TGChatViewController.h"
#import "TGFolderEditorViewController.h"
#import "TGPreferenceFlags.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGPopupMenu.h"
#import "TGSnackbar.h"
#import "TGSwipeGestureRecognizer.h"
#import "TGEmoji.h"
#import "TGActionsMenu.h"
#import "UIView+SafeTint.h"
#import "TGDiskCache.h"
#import "TGImageDecode.h"
#import "TGLaunchTiming.h"
#import <QuartzCore/QuartzCore.h>
#import "TGAlertView.h"
#import "TGChatListHelpers.h"
#import "TGChatListArchiveVisibility.h"
#import "TGFlattenContacts.h"
#import "TGPerfSlow.h"
#import "TGChatIdPickerViewController.h"
#import "TGChatCell.h"
#import "TGChatListViewControllerInternal.h"
#import "TGChatListListBridge.h"
#import "TGChatListRowModel.h"
#import "TGChatListViewController+RowModels.h"
#import "TGChatListRowCell.h"
#import "TGSettingsService.h"
#import "TGMessageService.h"
#import "TGChatService.h"

NSString *const TGChatListFirstLayoutCommittedNotification = @"TGChatListFirstLayoutCommittedNotification";

static void TGMarkFirstLayoutCommit(void) {
	CFAbsoluteTime laidOutAt = CFAbsoluteTimeGetCurrent();
	CFRunLoopObserverRef committed = CFRunLoopObserverCreateWithHandler(kCFAllocatorDefault,
		kCFRunLoopBeforeWaiting, NO, 2000001, ^(CFRunLoopObserverRef observer, CFRunLoopActivity activity) {
			(void)activity;
			CFRunLoopRemoveObserver(CFRunLoopGetMain(), observer, kCFRunLoopCommonModes);
			TGMarkLaunchStage([NSString stringWithFormat:@"first layout commit done: +%.1f ms",
				(CFAbsoluteTimeGetCurrent() - laidOutAt) * 1000.0]);
			[TGChatListFirstLayoutCommitted postObject:nil];
		});
	CFRunLoopAddObserver(CFRunLoopGetMain(), committed, kCFRunLoopCommonModes);
	CFRelease(committed);
}

@implementation TGChatListViewController

- (instancetype)init {
	TGChatListListBridge *list = [[TGChatListListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		_list = list;
		list.handler = self;
		[self buildRowCaches];
	}
	return self;
}

- (void)updateBarItems {
}

- (void)updateTableHeader {
}

- (void)refreshScreen {
	NSTimeInterval modelsStart = TGPerfSlowBegin();
	self.list.models = [self rowModels];
	TGPerfSlowFinish(@"chatlist rowModels", modelsStart);
	NSTimeInterval applyStart = TGPerfSlowBegin();
	[super refreshScreen];
	TGPerfSlowFinish(@"chatlist apply", applyStart);
	[self updateEmptyState];
}

- (void)buildRowCaches {
	self.chats = @[];
	self.avatars = [NSMutableDictionary dictionary];
	self.avatarMinis = [NSMutableDictionary dictionary];
	self.avatarsRequested = [NSMutableSet set];
	self.avatarsInFlight = [NSMutableSet set];
	self.avatarsFailedOnce = [NSMutableSet set];
	self.listUnread = [NSMutableDictionary dictionary];
	self.listUnreadIsNative = [NSMutableSet set];
	self.storyPostersById = [NSMutableDictionary dictionary];
	self.secretStatuses = [NSMutableDictionary dictionary];
	self.secretStatusesRequested = [NSMutableSet set];
	self.secretStatusesFailed = [NSMutableSet set];
	self.foldersPumped = [NSMutableSet set];
	self.chatsPendingDeletion = [NSMutableSet set];
	self.folderLimit = 60;
}

- (void)buildSearchBar {
	self.searchBar = [[UISearchBar alloc] initWithFrame:CGRectMake(0, 0, self.tableView.bounds.size.width, 44)];
	self.searchBar.delegate = self;
	self.searchBar.placeholder = TGStr_DialogList_SearchLabelCompact();
	[self styleSearchBar];
	[self rebuildTableHeader];
}

- (void)styleListTable {
	self.tableView.rowHeight = kRowHeight;
	[self applySeparatorStyle];

	if ([self respondsToSelector:@selector(setEdgesForExtendedLayout:)])
		self.edgesForExtendedLayout = UIRectEdgeNone;

	self.tableView.backgroundView = nil;
	self.tableView.backgroundColor = [[TGTheme shared] listBackgroundColour];
	self.view.layer.backgroundColor = [[TGTheme shared] listBackgroundColour].CGColor;
	self.tableView.separatorColor = [[TGTheme shared] separatorColour];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
	[[TGTheme shared] styleTabBar:self.tabBarController.tabBar];
}

- (void)viewDidLoad {
	[super viewDidLoad];

	self.title = [self defaultTitle];
	if (!self.showsArchive)
		[self loadActiveStoriesForPosters];

	[self installComposeButton];
	[self updateEditingChrome];

	[self buildSearchBar];

	[self styleListTable];

	[self installThemeObserver];
	[self installStoryObserver];
	[self installFolderObserver];
	[self installBirthdayObserver];
	[self installUnreadMessageCountObserver];
	[self installUnreadChatCountObserver];
	[self installUnconfirmedSessionObserver];
	[self installSecretChatStateObserver];

	if ([self.tabBarController isKindOfClass:[RootViewController class]])
		[(RootViewController *)self.tabBarController updateUnreadBadge];

	[self buildEmptyContainer];

	[self applyTitleView];
	[self installClientHandlers];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[self installClientHandlers];
	[self applyTitleView];
	[self applyBottomBarInset];
	[self rebuildTableHeader];
	[self resetSearchBarRevealOnAppear];
	NSIndexPath *selected = [self.tableView indexPathForSelectedRow];
	if (selected && ![self splitLayoutActive])
		[self.tableView deselectRowAtIndexPath:selected animated:animated];
	if ([self.tabBarController isKindOfClass:[RootViewController class]])
		[(RootViewController *)self.tabBarController updateUnreadBadge];
	[self reload];
}

- (void)viewWillDisappear:(BOOL)animated {
	[super viewWillDisappear:animated];
	[self closeOpenSwipeCellAnimated:NO];
	[TGPopupMenu dismiss];
	[TGActionsMenu dismiss];
	[self endInteractiveMoveIfNeeded];
}

- (void)viewDidLayoutSubviews {
	[self applyBottomBarInset];
	[super viewDidLayoutSubviews];
	static BOOL firstLayoutMarked = NO;
	if (!firstLayoutMarked) {
		firstLayoutMarked = YES;
		TGMarkLaunchStage(@"chat list first layout");
		TGMarkFirstLayoutCommit();
	}
	UIView *header = self.tableView.tableHeaderView;
	CGFloat width = self.tableView.bounds.size.width;
	if (header && width >= 1 && width != self.headerBuiltWidth)
		[self rebuildTableHeader];
	[self updateEmptyState];
}

- (void)applyBottomBarInset {
	CGFloat bottom = 0;
	id tabs = self.tabBarController;
	if ([tabs isKindOfClass:[RootViewController class]])
		bottom = [(RootViewController *)tabs tabBarInsetForController:self];

	if (self.bottomOverlayHeight == bottom)
		return;
	self.bottomOverlayHeight = bottom;
	[self.view setNeedsLayout];
}

- (void)dealloc {
	if (self.themeObserver)
		[[NSNotificationCenter defaultCenter] removeObserver:self.themeObserver];
	if (self.storyObserver)
		[[NSNotificationCenter defaultCenter] removeObserver:self.storyObserver];
	if (self.folderObserver)
		[[NSNotificationCenter defaultCenter] removeObserver:self.folderObserver];
	if (self.folderLayoutObserver)
		[[NSNotificationCenter defaultCenter] removeObserver:self.folderLayoutObserver];
	if (self.unreadMessageCountObserver)
		[[NSNotificationCenter defaultCenter] removeObserver:self.unreadMessageCountObserver];
	if (self.unreadChatCountObserver)
		[[NSNotificationCenter defaultCenter] removeObserver:self.unreadChatCountObserver];
	if (self.unconfirmedSessionObserver)
		[[NSNotificationCenter defaultCenter] removeObserver:self.unconfirmedSessionObserver];
	if (self.secretChatStateObserver)
		[[NSNotificationCenter defaultCenter] removeObserver:self.secretChatStateObserver];
	if (self.birthdayObserver)
		[[NSNotificationCenter defaultCenter] removeObserver:self.birthdayObserver];
	if (self.chatsChangedObserver)
		[[NSNotificationCenter defaultCenter] removeObserver:self.chatsChangedObserver];
	if (self.unreadBadgesObserver)
		[[NSNotificationCenter defaultCenter] removeObserver:self.unreadBadgesObserver];
	if (self.unreadReactionsObserver)
		[[NSNotificationCenter defaultCenter] removeObserver:self.unreadReactionsObserver];
	if (self.connectionStateObserver)
		[[NSNotificationCenter defaultCenter] removeObserver:self.connectionStateObserver];
	if (self.accountSwitchObserver)
		[[NSNotificationCenter defaultCenter] removeObserver:self.accountSwitchObserver];
}

- (void)applySeparatorStyle {
	self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
}

@end
