#import "RootViewController.h"
#import "TGClient.h"
#import "TGNotificationCatalog.h"
#import "TGDevice.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGCallsViewController.h"
#import "TGChatListViewController.h"
#import "TGContactsViewController.h"
#import "TGRootSettingsViewController.h"
#import "TGPreferenceFlags.h"
#import "TGPreferences.h"
#import "TGTabNavigationController.h"
#import "TGAccountManager.h"
#import "UIView+SafeTint.h"
#import "TGIcons.h"
#import "TGTheme.h"
#import "TGSettingsService.h"
#import "TGClient+Account.h"
#import "TGClient+Notifications.h"
#import "TGClient+TDSenders.h"
#import "TGLoginService.h"
#import "TGServiceNotificationAlert.h"
#import "TGFrozenAccountViewController.h"
#import "TGAgeVerificationViewController.h"
#import "TGTermsOfServiceUpdateViewController.h"
#import "TGCapabilities.h"
#import "AppDelegate.h"
#import "TGAlertView.h"

const int kTabIndexContacts = 0;
const int kTabIndexCalls = 1;
const int kTabIndexChats = 2;
const int kTabIndexSettings = 3;

static const NSInteger kRootServiceNotificationAlertTag = 941;

static NSString *TGTabBadgeText(NSInteger count) {
	if (count <= 0)
		return nil;
	if (count < 1000)
		return [NSString stringWithFormat:@"%ld", (long)count];
	if (count < 1000000)
		return [NSString stringWithFormat:@"%ldK", (long)(count / 1000)];
	return [NSString stringWithFormat:@"%ldM", (long)(count / 1000000)];
}

@interface TGDetailPlaceholderViewController : UIViewController
@property (nonatomic, strong) UIImageView *wallpaperView;
@property (nonatomic, strong) UILabel *emptyLabel;
@property (nonatomic, strong) id themeObserver;
@end

@implementation TGDetailPlaceholderViewController

- (void)loadView {
	[super loadView];

	UIImageView *wallpaperView = [[UIImageView alloc] initWithFrame:self.view.bounds];
	wallpaperView.contentMode = UIViewContentModeScaleAspectFill;
	wallpaperView.clipsToBounds = YES;
	wallpaperView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	[self.view addSubview:wallpaperView];
	self.wallpaperView = wallpaperView;

	UILabel *label = [[UILabel alloc] initWithFrame:self.view.bounds];
	label.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	label.backgroundColor = [UIColor clearColor];
	label.textAlignment = NSTextAlignmentCenter;
	label.numberOfLines = 0;
	label.font = [UIFont systemFontOfSize:22];
	label.text = TGStr_ChatList_StartMessaging();
	[self.view addSubview:label];
	self.emptyLabel = label;

	[self applyTheme];
}

- (void)viewDidLoad {
	[super viewDidLoad];
	__weak typeof(self) weakSelf = self;
	self.themeObserver = [TGThemeChanged observeOnMainQueue:^{
		[weakSelf applyTheme];
	}];
}

- (void)dealloc {
	if (self.themeObserver)
		[[NSNotificationCenter defaultCenter] removeObserver:self.themeObserver];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[self applyTheme];
}

- (void)viewDidAppear:(BOOL)animated {
	[super viewDidAppear:animated];
	[self applyTheme];
}

- (void)applyTheme {
	TGTheme *theme = [TGTheme shared];
	[theme restyleNavigationBar:self.navigationController.navigationBar];

	self.view.backgroundColor = [theme chatBackgroundColour];
	self.wallpaperView.image = [TGCapabilities canShowWallpaper] ? [theme wallpaper] : nil;
	self.emptyLabel.textColor = [UIColor colorWithWhite:0.55f alpha:1.0f];
	self.emptyLabel.shadowColor = [UIColor colorWithWhite:1.0f alpha:0.7f];
	self.emptyLabel.shadowOffset = CGSizeMake(0, 1);
}

@end

@interface RootViewController () <UITabBarControllerDelegate, UINavigationControllerDelegate,
	UISplitViewControllerDelegate, UIPopoverControllerDelegate, UIAlertViewDelegate>
@property (nonatomic, strong) NSArray *tabControllers;
@property (nonatomic, strong) NSMutableIndexSet *builtTabs;
@property (nonatomic, assign) BOOL isSplitMaster;
@property (nonatomic, strong) UISplitViewController *splitController;
@property (nonatomic, strong) RootViewController *splitMaster;
@property (nonatomic, strong) UINavigationController *detailNav;
@property (nonatomic, strong) UIPopoverController *masterPopover;
@property (nonatomic, strong) UIBarButtonItem *masterBarButtonItem;
@property (nonatomic, strong) UIBarButtonItem *detailCloseBarButtonItem;
@property (nonatomic, assign) NSInteger pendingIconBadge;
@property (nonatomic, assign) NSInteger pushedIconBadge;
@property (nonatomic, assign) BOOL iconBadgeScheduled;
@property (nonatomic, assign) BOOL iconBadgePushed;
@property (nonatomic, strong) id callsTabVisibilityObserverToken;
@property (nonatomic, strong) id localizationChangedObserverToken;
@property (nonatomic, strong) id freezeStateObserverToken;
@property (nonatomic, strong) id ageVerificationParametersObserverToken;
@property (nonatomic, strong) id termsOfServiceObserverToken;
@property (nonatomic, strong) id serviceNotificationObserverToken;
@property (nonatomic, strong) id themeChangedForDetailObserverToken;
@end

static __weak RootViewController *gSplitRoot = nil;
static BOOL gIconBadgePushed = NO;
static BOOL gFrozenScreenPresented = NO;
static BOOL gAgeVerificationScreenPresented = NO;
static BOOL gTermsOfServiceScreenPresented = NO;

@implementation RootViewController

- (void)viewDidLoad {
	[super viewDidLoad];
	if (gSplitRoot != nil && gSplitRoot != self)
		self.isSplitMaster = YES;

	if ([TGDevice isPadIdiom] && !self.isSplitMaster) {
		UISplitViewController *split = [self splitLayoutController];
		dispatch_async(dispatch_get_main_queue(), ^{
			UIWindow *window = [UIApplication sharedApplication].keyWindow;
			if (window.rootViewController == self)
				window.rootViewController = split;
		});
		return;
	}

	[self styleTabBar];
	[self buildTabs];
}

- (void)styleTabBar {
	self.tabBar.backgroundImage = [UIImage imageNamed:@"TabBarBackground"];
	UIImage *selected = [UIImage imageNamed:@"TabBarSelected"];
	self.tabBar.selectionIndicatorImage =
		[selected stretchableImageWithLeftCapWidth:(int)(selected.size.width / 2) topCapHeight:0];
}

- (UINavigationController *)placeholderTab {
	UIViewController *blank = [[UIViewController alloc] init];
	blank.view.backgroundColor = [UIColor colorWithRed:0.84f green:0.85f blue:0.87f alpha:1.0f];
	UINavigationController *nav =
		[[TGTabNavigationController alloc] initWithRootViewController:blank];
	[[TGTheme shared] styleNavigationBar:nav.navigationBar];
	return nav;
}

- (UIViewController *)rootControllerForTab:(NSUInteger)index {
	if (index == (NSUInteger)kTabIndexContacts)
		return [[TGContactsViewController alloc] init];
	if (index == (NSUInteger)kTabIndexCalls)
		return [[TGCallsViewController alloc] init];
	return [[TGRootSettingsViewController alloc] init];
}

- (void)materialiseTab:(int)index {
	if (index == kTabIndexChats || [self.builtTabs containsIndex:index])
		return;
	if (index < 0 || (NSUInteger)index >= self.tabControllers.count)
		return;
	[self.builtTabs addIndex:index];
	UINavigationController *nc = self.tabControllers[index];
	[nc setViewControllers:@[ [self rootControllerForTab:(NSUInteger)index] ] animated:NO];
}

- (void)materialiseController:(UIViewController *)controller {
	if (!self.tabControllers)
		return;
	NSUInteger index = [self.tabControllers indexOfObjectIdenticalTo:controller];
	if (index != NSNotFound)
		[self materialiseTab:(int)index];
}

- (int)tabIndexOfController:(UIViewController *)controller {
	if (!self.tabControllers)
		return kTabIndexChats;
	NSUInteger index = [self.tabControllers indexOfObjectIdenticalTo:controller];
	return index == NSNotFound ? kTabIndexChats : (int)index;
}

- (UITabBarItem *)tabBarItemForTab:(int)tab {
	NSArray *names = @[ TGStr_Contacts_Title(), TGStr_Calls_TabTitle(),
		TGStr_DialogList_TabTitle(), TGStr_Settings_Title() ];
	NSArray *icons = @[ @"TabIconContacts", @"TabIconCalls", @"TabIconMessages", @"TabIconSettings" ];
	UIImage *unselected = [UIImage imageNamed:icons[tab]];
	UIImage *selected = [UIImage imageNamed:[icons[tab] stringByAppendingString:@"_Highlighted"]];

	UITabBarItem *item = [[UITabBarItem alloc] initWithTitle:names[tab] image:nil tag:tab];
	[item setFinishedSelectedImage:selected withFinishedUnselectedImage:unselected];
	UIFont *font = [UIFont boldSystemFontOfSize:10.0f];
	[item setTitleTextAttributes:@{
		UITextAttributeTextColor : [UIColor colorWithRed:0x99 / 255.0f green:0x99 / 255.0f blue:0x99 / 255.0f alpha:1.0f],
		UITextAttributeFont : font
	} forState:UIControlStateNormal];
	[item setTitleTextAttributes:@{
		UITextAttributeTextColor : [UIColor whiteColor],
		UITextAttributeFont : font
	} forState:UIControlStateSelected];
	return item;
}

- (void)buildTabs {
	if (self.callsTabVisibilityObserverToken) {
		[[NSNotificationCenter defaultCenter] removeObserver:self.callsTabVisibilityObserverToken];
		self.callsTabVisibilityObserverToken = nil;
	}
	if (self.localizationChangedObserverToken) {
		[[NSNotificationCenter defaultCenter] removeObserver:self.localizationChangedObserverToken];
		self.localizationChangedObserverToken = nil;
	}
	if (self.freezeStateObserverToken) {
		[[NSNotificationCenter defaultCenter] removeObserver:self.freezeStateObserverToken];
		self.freezeStateObserverToken = nil;
	}
	if (self.ageVerificationParametersObserverToken) {
		[[NSNotificationCenter defaultCenter] removeObserver:self.ageVerificationParametersObserverToken];
		self.ageVerificationParametersObserverToken = nil;
	}
	if (self.termsOfServiceObserverToken) {
		[[NSNotificationCenter defaultCenter] removeObserver:self.termsOfServiceObserverToken];
		self.termsOfServiceObserverToken = nil;
	}
	if (self.serviceNotificationObserverToken) {
		[[NSNotificationCenter defaultCenter] removeObserver:self.serviceNotificationObserverToken];
		self.serviceNotificationObserverToken = nil;
	}
	self.builtTabs = [NSMutableIndexSet indexSet];

	TGChatListViewController *chats = [[TGChatListViewController alloc] init];
	TGTabNavigationController *chatsNC =
		[[TGTabNavigationController alloc] initWithRootViewController:chats];
	self.tabControllers = @[ [self placeholderTab], [self placeholderTab], chatsNC, [self placeholderTab] ];
	[self.builtTabs addIndex:kTabIndexChats];
	for (int tab = 0; tab < 4; tab++) {
		UINavigationController *nc = self.tabControllers[tab];
		nc.tabBarItem = [self tabBarItemForTab:tab];
		nc.delegate = self;
	}
	self.delegate = self;
	[self setViewControllers:[self visibleTabControllers] animated:NO];
	[self selectTab:kTabIndexChats];
	if ([TGDevice isPadIdiom]) {
		__weak RootViewController *weakSelf = self;
		dispatch_async(dispatch_get_main_queue(), ^{
			[weakSelf selectTab:kTabIndexChats];
		});
	}

	__weak typeof(self) weakSelf = self;
	self.callsTabVisibilityObserverToken = [TGCallsTabVisibilityChanged observe:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf callsTabVisibilityChanged];
	}];
	self.localizationChangedObserverToken = [TGLocalizationDidChange observe:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf localizationChanged];
	}];

	self.freezeStateObserverToken = [TGFreezeStateDidChange observe:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf freezeStateChanged];
	}];
	self.ageVerificationParametersObserverToken = [TGAgeVerificationParametersDidChange observe:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf ageVerificationParametersChanged];
	}];
	self.termsOfServiceObserverToken = [TGTermsOfServiceDidChange observe:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf termsOfServiceUpdateChanged];
	}];
	self.serviceNotificationObserverToken = [TGServiceNotificationDidArrive
		observeOnMainQueue:^(TGServiceNotificationDidArrivePayload *payload) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			[strongSelf showServiceNotification:payload];
		}];
	dispatch_async(dispatch_get_main_queue(), ^{
		[self freezeStateChanged];
		[self ageVerificationParametersChanged];
		[self termsOfServiceUpdateChanged];
	});

}

#pragma mark - split layout (iPad only)

- (UISplitViewController *)splitLayoutController {
	if (![TGDevice isPadIdiom] || self.isSplitMaster)
		return nil;
	if (!self.splitController)
		[self buildSplitLayout];
	return self.splitController;
}

- (void)buildSplitLayout {
	if (self.splitController)
		return;
	gSplitRoot = self;

	RootViewController *master = [[RootViewController alloc] init];
	master.isSplitMaster = YES;
	self.splitMaster = master;

	self.detailNav = [[UINavigationController alloc]
		initWithRootViewController:[[TGDetailPlaceholderViewController alloc] init]];
	self.detailNav.delegate = self;
	[[TGTheme shared] styleNavigationBar:self.detailNav.navigationBar];

	self.splitController = [[UISplitViewController alloc] init];
	self.splitController.delegate = self;
	self.splitController.viewControllers = @[ master, self.detailNav ];

	__weak RootViewController *weakSelf = self;
	dispatch_async(dispatch_get_main_queue(), ^{
		[weakSelf restyleDetailNavigationBar];
	});
	self.themeChangedForDetailObserverToken = [TGThemeChanged observe:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf themeChangedForDetail];
	}];
}

- (void)dealloc {
	[[NSNotificationCenter defaultCenter] removeObserver:self];
	if (self.callsTabVisibilityObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.callsTabVisibilityObserverToken];
	if (self.localizationChangedObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.localizationChangedObserverToken];
	if (self.freezeStateObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.freezeStateObserverToken];
	if (self.ageVerificationParametersObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.ageVerificationParametersObserverToken];
	if (self.termsOfServiceObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.termsOfServiceObserverToken];
	if (self.serviceNotificationObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.serviceNotificationObserverToken];
	if (self.themeChangedForDetailObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.themeChangedForDetailObserverToken];
}

- (void)themeChangedForDetail {
	[self restyleDetailNavigationBar];
}

- (BOOL)isSplitLayoutActive {
	if (self.isSplitMaster)
		return [[RootViewController splitRootController] splitController] != nil;
	return self.splitController != nil;
}

+ (RootViewController *)splitRootController {
	return gSplitRoot;
}

+ (void)forgetSplitLayout {
	gSplitRoot = nil;
}

+ (BOOL)isSplitLayoutActive {
	RootViewController *root = gSplitRoot;
	return root != nil && root.splitController != nil;
}

- (UINavigationController *)detailNavigationController {
	if (self.isSplitMaster)
		return [[RootViewController splitRootController] detailNavigationController];
	return self.detailNav;
}

+ (UINavigationController *)detailNavigationController {
	return [gSplitRoot detailNavigationController];
}

- (void)restyleDetailNavigationBar {
	if (self.isSplitMaster) {
		[[RootViewController splitRootController] restyleDetailNavigationBar];
		return;
	}
	if (self.detailNav)
		[[TGTheme shared] restyleNavigationBar:self.detailNav.navigationBar];
}

- (void)dismissMasterPopover {
	if (self.masterPopover.popoverVisible)
		[self.masterPopover dismissPopoverAnimated:YES];
}

- (void)applyMasterBarButtonTo:(UIViewController *)controller {
	[self applyDetailChromeTo:controller];
}

- (BOOL)detailRootNeedsCloseButton:(UIViewController *)controller {
	if (!controller || [controller isKindOfClass:[TGDetailPlaceholderViewController class]])
		return NO;
	return [self.detailNav.viewControllers firstObject] == controller;
}

- (void)applyDetailChromeTo:(UIViewController *)controller {
	if (!controller)
		return;

	BOOL isDetailRoot = [self.detailNav.viewControllers firstObject] == controller;
	if (!isDetailRoot) {
		if (controller.navigationItem.leftBarButtonItem == self.masterBarButtonItem)
			controller.navigationItem.leftBarButtonItem = nil;
		return;
	}

	NSMutableArray *items = [NSMutableArray array];
	if (self.masterBarButtonItem)
		[items addObject:self.masterBarButtonItem];
	if ([self detailRootNeedsCloseButton:controller]) {
		if (!self.detailCloseBarButtonItem) {
			NSString *closeTitle = TGStr_Common_Close();
			UIBarButtonItem *closeItem =
				[TGIcons headerBarButtonItemWithTitle:closeTitle
												 bold:NO
											   target:self
											   action:@selector(detailCloseTapped)];
			self.detailCloseBarButtonItem = closeItem;
		}
		[items addObject:self.detailCloseBarButtonItem];
	}

	if (items.count > 1)
		controller.navigationItem.leftBarButtonItems = items;
	else
		controller.navigationItem.leftBarButtonItem = [items firstObject];
}

- (void)detailCloseTapped {
	[self showDetailEmptyState];
}

- (BOOL)presentInDetail:(UIViewController *)controller {
	if (self.isSplitMaster)
		return [[RootViewController splitRootController] presentInDetail:controller];
	if (!self.splitController || !controller)
		return NO;
	[self dismissMasterPopover];
	[self.detailNav setViewControllers:@[ controller ] animated:NO];
	[self applyDetailChromeTo:controller];
	[self restyleDetailNavigationBar];
	return YES;
}

+ (BOOL)presentInDetail:(UIViewController *)controller {
	return [gSplitRoot presentInDetail:controller];
}

- (BOOL)pushInDetail:(UIViewController *)controller {
	if (self.isSplitMaster)
		return [[RootViewController splitRootController] pushInDetail:controller];
	if (!self.splitController || !controller)
		return NO;
	[self dismissMasterPopover];
	UIViewController *root = [self.detailNav.viewControllers firstObject];
	if ([root isKindOfClass:[TGDetailPlaceholderViewController class]])
		return [self presentInDetail:controller];
	[self.detailNav pushViewController:controller animated:YES];
	[self restyleDetailNavigationBar];
	return YES;
}

+ (BOOL)pushInDetail:(UIViewController *)controller {
	return [gSplitRoot pushInDetail:controller];
}

- (void)showDetailEmptyState {
	if (self.isSplitMaster) {
		[[RootViewController splitRootController] showDetailEmptyState];
		return;
	}
	if (!self.splitController)
		return;
	[self presentInDetail:[[TGDetailPlaceholderViewController alloc] init]];
}

+ (void)showDetailEmptyState {
	[gSplitRoot showDetailEmptyState];
}

#pragma mark - UISplitViewControllerDelegate

- (BOOL)splitViewController:(UISplitViewController *)svc
	shouldHideViewController:(UIViewController *)vc
			   inOrientation:(UIInterfaceOrientation)orientation {
	return NO;
}

- (void)splitViewController:(UISplitViewController *)svc
	 willHideViewController:(UIViewController *)aViewController
		  withBarButtonItem:(UIBarButtonItem *)barButtonItem
	   forPopoverController:(UIPopoverController *)pc {
	barButtonItem.title = TGStr_DialogList_Title();
	self.masterBarButtonItem = barButtonItem;
	self.masterPopover = pc;
	pc.delegate = self;
	[self applyMasterBarButtonTo:self.detailNav.topViewController];
	[self restyleDetailNavigationBar];
}

- (void)splitViewController:(UISplitViewController *)svc
	   willShowViewController:(UIViewController *)aViewController
	invalidatingBarButtonItem:(UIBarButtonItem *)barButtonItem {
	UIViewController *top = self.detailNav.topViewController;
	if (top.navigationItem.leftBarButtonItem == barButtonItem)
		top.navigationItem.leftBarButtonItem = nil;
	top.navigationItem.leftBarButtonItems = nil;
	self.masterBarButtonItem = nil;
	self.masterPopover = nil;
	[self applyDetailChromeTo:[self.detailNav.viewControllers firstObject]];
	[self restyleDetailNavigationBar];
}

- (void)splitViewController:(UISplitViewController *)svc
			popoverController:(UIPopoverController *)pc
	willPresentViewController:(UIViewController *)aViewController {
	self.masterPopover = pc;
}

#pragma mark - rotation

- (void)willAnimateRotationToInterfaceOrientation:(UIInterfaceOrientation)orientation
										 duration:(NSTimeInterval)duration {
	[super willAnimateRotationToInterfaceOrientation:orientation duration:duration];
	[self restyleDetailNavigationBar];
}

- (BOOL)shouldAutorotate {
	if ([TGDevice isPadIdiom])
		return YES;
	return [super shouldAutorotate];
}

- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
	if ([TGDevice isPadIdiom])
		return UIInterfaceOrientationMaskAll;
	return [super supportedInterfaceOrientations];
}

#pragma mark - tabs

+ (BOOL)callsTabEnabled {
	return [TGPreferences callsTabEnabled];
}

+ (void)setCallsTabEnabled:(BOOL)enabled {
	if (enabled == [RootViewController callsTabEnabled])
		return;
	[TGPreferences setCallsTabEnabled:enabled];
	[TGCallsTabVisibilityChanged postObject:nil];
}

+ (NSArray *)defaultVisibleTabs {
	if ([RootViewController callsTabEnabled])
		return @[ @(kTabIndexContacts), @(kTabIndexCalls), @(kTabIndexChats), @(kTabIndexSettings) ];
	return @[ @(kTabIndexContacts), @(kTabIndexChats), @(kTabIndexSettings) ];
}

- (NSArray *)visibleTabControllers {
	NSMutableArray *controllers = [NSMutableArray array];
	for (NSNumber *tab in [RootViewController defaultVisibleTabs])
		[controllers addObject:self.tabControllers[tab.intValue]];
	return controllers;
}

- (UINavigationController *)navigationControllerForTab:(int)tab {
	if (self.splitMaster)
		return [self.splitMaster navigationControllerForTab:tab];
	if (tab < 0 || (NSUInteger)tab >= self.tabControllers.count)
		return nil;
	return self.tabControllers[tab];
}

- (void)selectTab:(int)tab {
	if (self.splitMaster) {
		[self.splitMaster selectTab:tab];
		return;
	}
	UINavigationController *controller = [self navigationControllerForTab:tab];
	if (!controller)
		return;
	if (![[super viewControllers] containsObject:controller])
		controller = [self navigationControllerForTab:kTabIndexChats];
	[self setSelectedViewController:controller];
}

- (BOOL)tabBarController:(UITabBarController *)tabBarController
	shouldSelectViewController:(UIViewController *)viewController {
	[self materialiseController:viewController];
	return YES;
}

- (void)viewDidAppear:(BOOL)animated {
	[super viewDidAppear:animated];
	[self updateUnreadBadge];
}

- (void)navigationController:(UINavigationController *)navigationController
	  willShowViewController:(UIViewController *)viewController
					animated:(BOOL)animated {
	[[TGTheme shared] styleNavigationBar:navigationController.navigationBar];
}

- (void)callsTabVisibilityChanged {
	if (!self.tabControllers)
		return;
	int selected = [self tabIndexOfController:[super selectedViewController]];
	[super setViewControllers:[self visibleTabControllers] animated:NO];
	[self selectTab:selected];
}

- (void)localizationChanged {
	if ([super viewControllers].count == 0)
		return;

	int selected = [self tabIndexOfController:[super selectedViewController]];
	NSMutableIndexSet *wasBuilt = [self.builtTabs mutableCopy];
	[self buildTabs];
	for (NSInteger index = [wasBuilt firstIndex]; index != NSNotFound;
		 index = [wasBuilt indexGreaterThanIndex:index])
		[self materialiseTab:(int)index];
	[self selectTab:selected];

	if ([TGDevice isPadIdiom] && [RootViewController detailNavigationController])
		[RootViewController presentInDetail:[[TGDetailPlaceholderViewController alloc] init]];
}

- (void)freezeStateChanged {
	if (![TGSettingsService isFrozen]) {
		gFrozenScreenPresented = NO;
		return;
	}
	if (gFrozenScreenPresented || self.presentedViewController)
		return;
	gFrozenScreenPresented = YES;
	TGFrozenAccountViewController *screen = [[TGFrozenAccountViewController alloc] init];
	UINavigationController *nav = [[UINavigationController alloc]
		initWithRootViewController:screen];
	[[TGTheme shared] styleNavigationBar:nav.navigationBar];
	[self presentViewController:nav animated:YES completion:nil];
}

- (void)ageVerificationParametersChanged {
	if (![TGSettingsService ageVerificationRequired]) {
		gAgeVerificationScreenPresented = NO;
		return;
	}
	if (gAgeVerificationScreenPresented || self.presentedViewController)
		return;
	gAgeVerificationScreenPresented = YES;
	TGAgeVerificationViewController *screen = [[TGAgeVerificationViewController alloc] init];
	UINavigationController *nav = [[UINavigationController alloc]
		initWithRootViewController:screen];
	[[TGTheme shared] styleNavigationBar:nav.navigationBar];
	[self presentViewController:nav animated:YES completion:nil];
}

- (void)termsOfServiceUpdateChanged {
	if (![TGSettingsService hasPendingTermsOfServiceUpdate]) {
		gTermsOfServiceScreenPresented = NO;
		return;
	}
	if (gTermsOfServiceScreenPresented || self.presentedViewController)
		return;
	gTermsOfServiceScreenPresented = YES;
	TGTermsOfServiceUpdateViewController *screen = [[TGTermsOfServiceUpdateViewController alloc] init];
	UINavigationController *nav = [[UINavigationController alloc]
		initWithRootViewController:screen];
	[[TGTheme shared] styleNavigationBar:nav.navigationBar];
	[self presentViewController:nav animated:YES completion:nil];
}

- (void)showServiceNotification:(TGServiceNotificationDidArrivePayload *)payload {
	NSString *text = payload.text;
	if (![text isKindOfClass:NSString.class] || !text.length)
		return;
	BOOL needsLogOut = payload.needsLogOut;
	TGAlertView *notice = [TGAlertView alloc];
	notice = [notice initWithTitle:TGStr_Notification_ServiceNoticeTitle()
						   message:text
						  delegate:needsLogOut ? self : nil
				 cancelButtonTitle:needsLogOut ? TGStr_Common_Cancel()
											   : TGStr_Common_OK()
				 otherButtonTitles:needsLogOut ? TGStr_Settings_Logout() : nil, nil];
	notice.tag = kRootServiceNotificationAlertTag;
	[notice show];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (alertView.tag != kRootServiceNotificationAlertTag)
		return;
	if (buttonIndex == alertView.cancelButtonIndex)
		return;
	[TGLoginService logOutWithCompletion:nil];
}

- (NSArray *)viewControllers {
	if (self.splitMaster)
		return self.splitMaster.viewControllers;
	return [super viewControllers];
}

- (NSUInteger)selectedIndex {
	if (self.splitMaster)
		return self.splitMaster.selectedIndex;
	return [super selectedIndex];
}

- (void)setSelectedIndex:(NSUInteger)selectedIndex {
	if (self.splitMaster) {
		[self.splitMaster setSelectedIndex:selectedIndex];
		return;
	}
	if (selectedIndex >= [super viewControllers].count)
		return;
	[self setSelectedViewController:[super viewControllers][selectedIndex]];
}

- (UIViewController *)selectedViewController {
	if (self.splitMaster)
		return self.splitMaster.selectedViewController;
	return [super selectedViewController];
}

- (void)setSelectedViewController:(UIViewController *)selectedViewController {
	if (self.splitMaster) {
		[self.splitMaster setSelectedViewController:selectedViewController];
		return;
	}
	[self materialiseController:selectedViewController];
	[super setSelectedViewController:selectedViewController];
}

- (int)unreadInChats:(NSArray *)chats {
	return [TGSettingsService unreadBadgeCountInChats:chats];
}

- (void)pushIconBadge {
	if (![UIApplication instancesRespondToSelector:@selector(setApplicationIconBadgeNumber:)])
		return;
	if (self.iconBadgePushed && self.pendingIconBadge == self.pushedIconBadge)
		return;
	self.iconBadgePushed = YES;
	self.pushedIconBadge = self.pendingIconBadge;
	gIconBadgePushed = YES;
	[UIApplication sharedApplication].applicationIconBadgeNumber = self.pendingIconBadge;
}

+ (BOOL)iconBadgeWasPushed {
	return gIconBadgePushed;
}

- (void)updateUnreadBadge {
	if (self.splitMaster) {
		[self.splitMaster updateUnreadBadge];
		return;
	}
	if (!self.tabControllers)
		return;
	NSInteger total = [self unreadInChats:[TGSettingsService chats]];
	total += [self unreadInChats:[TGSettingsService archivedChats]];
	if (total < 0)
		total = 0;
	[self navigationControllerForTab:kTabIndexChats].tabBarItem.badgeValue = TGTabBadgeText(total);
	[[TGAccountManager shared] noteUnreadCount:total];

	NSInteger badgeTotal = [TGSettingsService totalUnreadBadgeCount];
	if (self.iconBadgeScheduled && badgeTotal == self.pendingIconBadge)
		return;
	self.iconBadgeScheduled = YES;
	self.pendingIconBadge = badgeTotal;
	[NSObject cancelPreviousPerformRequestsWithTarget:self
											 selector:@selector(pushIconBadge)
											   object:nil];
	[self performSelector:@selector(pushIconBadge) withObject:nil afterDelay:1.5];
}

@end
