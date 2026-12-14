#import "TDUser.h"
#import "TGFriendlyError.h"
#import "TGStoryService.h"
#import "TGPreferences.h"
#import "TDError.h"
#import "TDNetworkType.h"
#import "TGStorySettingsViewController.h"
#import "TGStoryListViewController.h"
#import "TGAccountManager.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGClient.h"
#import "TGClient+Contacts.h"
#import "TGClient+Stories.h"
#import "TGContactsService.h"
#import "TGSettingsService.h"
#import "TGLocalization.h"
#import "TGSnackbar.h"
#import "TGStoryContactPicker.h"
#import "TGStoryHelpers.h"
#import "TGStrings.h"

@interface TGStorySettingsViewController () <TGStorySettingsBridge>
@property (nonatomic, assign) NSInteger closeFriendsCount;
@property (nonatomic, assign) NSInteger hiddenCount;
@property (nonatomic, assign) NSInteger exceptionCount;
- (void)loadCounts;
- (NSString *)reactionSource;
- (BOOL)preloadOnNetwork:(TDNetworkTypeKind)kind;
- (void)setPreloadOnNetwork:(TDNetworkTypeKind)kind on:(BOOL)on completion:(void (^)(BOOL success))completion;
- (void)showMessage:(NSString *)message;
@end

static void TGStorePreloadOnNetwork(BOOL on, TDNetworkTypeKind kind) {
	if (kind == TDNetworkTypeKindNetworkTypeMobile)
		[TGPreferences setStoryPreloadOnMobile:on];
	else
		[TGPreferences setStoryPreloadOnWifi:on];
}

@implementation TGStorySettingsViewController

- (instancetype)init {
	self = [super init];
	if (!self)
		return nil;
	self.bridge = self;
	return self;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	[self loadCounts];
	completion(nil);
}

- (TGStorySettingsContent *)content {
	TGStorySettingsContent *content = [[TGStorySettingsContent alloc] init];
	content.closeFriendsText = [NSString stringWithFormat:@"%d", (int)self.closeFriendsCount];
	content.exceptionCountText = [NSString stringWithFormat:@"%d", (int)self.exceptionCount];
	content.hiddenCountText = [NSString stringWithFormat:@"%d", (int)self.hiddenCount];
	content.preloadOnMobile = [self preloadOnNetwork:TDNetworkTypeKindNetworkTypeMobile];
	content.preloadOnWifi = [self preloadOnNetwork:TDNetworkTypeKindNetworkTypeWiFi];
	content.reactionSourceTitle = [self reactionSourceTitle];
	return content;
}

- (void)loadCounts {
	__weak TGStorySettingsViewController *weakSelf = self;
	[TGContactsService contactCloseFriendsWithCompletion:^(NSArray *users, TDError *error) {
		TGStorySettingsViewController *strongSelf = weakSelf;
		if (strongSelf == nil || error != nil)
			return;
		strongSelf.closeFriendsCount = (NSInteger)users.count;
		[strongSelf refreshScreen];
	}];
	[TGStoryService hiddenStoryPostersWithCompletion:^(NSArray *users, TDError *error) {
		TGStorySettingsViewController *strongSelf = weakSelf;
		if (strongSelf == nil || error != nil)
			return;
		strongSelf.hiddenCount = (NSInteger)users.count;
		[strongSelf refreshScreen];
	}];
	[TGSettingsService storyNotificationExceptionsWithCompletion:^(NSArray *chats, TDError *error) {
		TGStorySettingsViewController *strongSelf = weakSelf;
		if (strongSelf == nil || error != nil)
			return;
		strongSelf.exceptionCount = (NSInteger)chats.count;
		[strongSelf refreshScreen];
	}];
}

- (void)showMessage:(NSString *)message {
	[[[TGAlertView alloc] initWithTitle:nil
								message:message
					  cancelButtonTitle:TGStr_Common_OK()
						  okButtonTitle:nil
						completionBlock:nil] show];
}

- (NSString *)reactionSource {
	NSString *value = [[NSUserDefaults standardUserDefaults]
		stringForKey:[TGAccountManager defaultsKey:@"TGStoryReactionSource"]];
	return value.length > 0 ? value : @"all";
}

- (NSString *)reactionSourceTitle {
	NSString *value = [self reactionSource];
	if ([value isEqualToString:@"contacts"])
		return TGStr_PrivacySettings_LastSeenContacts();
	if ([value isEqualToString:@"none"])
		return TGStr_PrivacySettings_LastSeenNobody();
	return TGStr_PrivacySettings_LastSeenEverybody();
}

- (BOOL)preloadOnNetwork:(TDNetworkTypeKind)kind {
	if (kind == TDNetworkTypeKindNetworkTypeMobile)
		return [TGPreferences storyPreloadOnMobile];
	return [TGPreferences storyPreloadOnWifi];
}

- (void)setPreloadOnNetwork:(TDNetworkTypeKind)kind on:(BOOL)on completion:(void (^)(BOOL success))completion {
	[TGStoryService setStoryPreloading:on onNetwork:kind completion:^(TDError *error) {
		if (error == nil) {
			TGStorePreloadOnNetwork(on, kind);
			completion(YES);
			return;
		}
		[[[TGAlertView alloc] initWithTitle:TGStr_Error_Setting_Change()
					message:TGFriendlyErrorText(error.message, TGStr_Toast_CouldNotChangeStoryPreload())
					cancelButtonTitle:TGStr_Common_OK()
					okButtonTitle:nil
					completionBlock:nil] show];
		completion(NO);
	}];
}

- (void)setPreloadOnMobile:(BOOL)on completion:(void (^)(BOOL success))completion {
	[self setPreloadOnNetwork:TDNetworkTypeKindNetworkTypeMobile on:on completion:completion];
}

- (void)setPreloadOnWifi:(BOOL)on completion:(void (^)(BOOL success))completion {
	[self setPreloadOnNetwork:TDNetworkTypeKindNetworkTypeWiFi on:on completion:completion];
}

- (void)askReactionSource {
	NSArray *titles = [NSArray arrayWithObjects:
			TGStr_PrivacySettings_LastSeenEverybody(),
			TGStr_PrivacySettings_LastSeenContacts(),
			TGStr_PrivacySettings_LastSeenNobody(), nil];
	NSArray *values = [NSArray arrayWithObjects:@"all", @"contacts", @"none", nil];

	NSMutableArray *actions = [[NSMutableArray alloc] init];
	for (NSString *title in titles)
		[actions addObject:[[TGActionSheetAction alloc] initWithTitle:title action:title]];

	__weak TGStorySettingsViewController *weakSelf = self;
	TGActionSheet *sheet = [TGActionSheet alloc];
	sheet = [sheet initWithTitle:TGStr_Notifications_Reactions_SheetTitleStories()
						 actions:actions
					 actionBlock:^(id target, NSString *action) {
						 (void)target;
						 TGStorySettingsViewController *strongSelf = weakSelf;
						 if (strongSelf == nil)
							 return;
						 NSInteger index = [titles indexOfObject:action];
						 if (index == NSNotFound)
							 return;
						 NSString *source = [values objectAtIndex:index];
						 NSString *defaultsKey = [TGAccountManager defaultsKey:@"TGStoryReactionSource"];
						[TGStoryService setStoryReactionNotificationSource:source completion:^(TDError *error) {
							if (error != nil) {
								[weakSelf showMessage:TGStr_Toast_CouldNotChangeReactionNotifications()];
								return;
							}
							[[NSUserDefaults standardUserDefaults] setObject:source forKey:defaultsKey];
							[[NSUserDefaults standardUserDefaults] synchronize];
							[weakSelf refreshScreen];
						}];
					 }
						  target:self];
	[sheet tg_showFromRect:[self rectForRowWithIdentifier:@"reaction_source"] inView:self.tableView];
}

- (void)editCloseFriends {
	__weak TGStorySettingsViewController *weakSelf = self;
	[TGContactsService contactCloseFriendsWithCompletion:^(NSArray *users, TDError *error) {
		TGStorySettingsViewController *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		if (error != nil) {
			[TGSnackbar showInView:strongSelf.navigationController.view
							  text:TGStr_Toast_CouldNotLoadCloseFriends()
						   seconds:2
						  onCommit:nil];
			return;
		}

		NSMutableArray *current = [[NSMutableArray alloc] init];
		for (TDUser *user in users)
			[current addObject:@(user.identifier)];

		[TGStoryContactPicker presentFrom:strongSelf
							   anchorRect:[strongSelf rectForRowWithIdentifier:@"close_friends"]
							   anchorView:strongSelf.tableView
									title:TGStr_PrivacySettings_LastSeenCloseFriends()
							  preselected:current
								   picked:^(NSArray *userIds) {
									   TGStorySettingsViewController *innerSelf = weakSelf;
									   if (innerSelf == nil || userIds == nil)
										   return;
									   [TGContactsService setCloseFriends:userIds completion:^(TDError *error) {
										   TGStorySettingsViewController *doneSelf = weakSelf;
										   if (doneSelf == nil)
											   return;
										   if (error != nil) {
											   [TGSnackbar showInView:doneSelf.navigationController.view
																  text:TGStr_Toast_CouldNotSaveCloseFriends()
															   seconds:2
															  onCommit:nil];
											   return;
										   }
										   doneSelf.closeFriendsCount = (NSInteger)userIds.count;
										   [doneSelf refreshScreen];
									   }];
								   }];
	}];
}

- (void)openExceptions {
	[TGStoryListViewController pushMode:TGStoryListExceptions
								 chatId:0
								  title:TGStr_Notifications_MessageNotificationsExceptions()
								   from:self];
}

- (void)openHiddenPosters {
	[TGStoryListViewController pushMode:TGStoryListHidden
								 chatId:0
								  title:TGStr_Story_Privacy_ExcludedPeople()
								   from:self];
}

@end
