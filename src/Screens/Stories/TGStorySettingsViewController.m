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

typedef NS_ENUM(NSInteger, TGStoryReactionSource) {
	TGStoryReactionSourceAll,
	TGStoryReactionSourceContacts,
	TGStoryReactionSourceNone,
};

@interface TGStorySettingsViewController () <TGStorySettingsBridge>
@property (nonatomic, assign) NSInteger closeFriendsCount;
@property (nonatomic, assign) NSInteger hiddenCount;
@property (nonatomic, assign) NSInteger exceptionCount;
- (void)loadCounts;
- (TGStoryReactionSource)reactionSource;
- (void)setReactionSource:(TGStoryReactionSource)source;
- (BOOL)preloadOnNetwork:(TDNetworkTypeKind)kind;
- (void)setPreloadOnNetwork:(TDNetworkTypeKind)kind on:(BOOL)on completion:(void (^)(BOOL success))completion;
- (void)showMessage:(NSString *)message;
@end

static TGStoryReactionSource TGStoryReactionSourceNamed(NSString *name) {
	if ([name isEqualToString:@"contacts"])
		return TGStoryReactionSourceContacts;
	if ([name isEqualToString:@"none"])
		return TGStoryReactionSourceNone;
	return TGStoryReactionSourceAll;
}

static NSString *TGStoryReactionSourceName(TGStoryReactionSource source) {
	switch (source) {
		case TGStoryReactionSourceAll:
			return @"all";
		case TGStoryReactionSourceContacts:
			return @"contacts";
		case TGStoryReactionSourceNone:
			return @"none";
	}
	return nil;
}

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

- (TGStoryReactionSource)reactionSource {
	NSString *value = [[NSUserDefaults standardUserDefaults]
		stringForKey:[TGAccountManager defaultsKey:@"TGStoryReactionSource"]];
	return TGStoryReactionSourceNamed(value);
}

- (void)setReactionSource:(TGStoryReactionSource)source {
	__weak TGStorySettingsViewController *weakSelf = self;
	NSString *name = TGStoryReactionSourceName(source);
	NSString *defaultsKey = [TGAccountManager defaultsKey:@"TGStoryReactionSource"];
	[TGStoryService setStoryReactionNotificationSource:name completion:^(TDError *error) {
		if (error != nil) {
			[weakSelf showMessage:TGStr_Toast_CouldNotChangeReactionNotifications()];
			return;
		}
		[[NSUserDefaults standardUserDefaults] setObject:name forKey:defaultsKey];
		[[NSUserDefaults standardUserDefaults] synchronize];
		[weakSelf refreshScreen];
	}];
}

- (NSString *)reactionSourceTitle {
	switch ([self reactionSource]) {
		case TGStoryReactionSourceAll:
			return TGStr_PrivacySettings_LastSeenEverybody();
		case TGStoryReactionSourceContacts:
			return TGStr_PrivacySettings_LastSeenContacts();
		case TGStoryReactionSourceNone:
			return TGStr_PrivacySettings_LastSeenNobody();
	}
	return nil;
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

- (TGActionSheetAction *)reactionSourceActionWithTitle:(NSString *)title source:(TGStoryReactionSource)source {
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
