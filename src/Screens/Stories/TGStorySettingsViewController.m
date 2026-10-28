#import "TDError.h"
#import "TGStorySettingsViewController.h"
#import "TGStorySettingsScreen.h"
#import "TGStoryListViewController.h"
#import "TGAccountManager.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGClient.h"
#import "TGClient+Contacts.h"
#import "TGClient+Notifications.h"
#import "TGClient+Stories.h"
#import "TGLocalization.h"
#import "TGSnackbar.h"
#import "TGStoryContactPicker.h"
#import "TGStoryHelpers.h"
#import "TGStrings.h"

@interface TGStorySettingsViewController () <TGStorySettingsScreenSource>
@property (nonatomic, assign) NSInteger closeFriendsCount;
@property (nonatomic, assign) NSInteger hiddenCount;
@property (nonatomic, assign) NSInteger exceptionCount;
- (void)loadCounts;
- (NSString *)reactionSource;
- (BOOL)preloadOnNetwork:(NSString *)type;
- (void)setPreloadOnNetwork:(NSString *)type on:(BOOL)on completion:(void (^)(BOOL success))completion;
- (void)showMessage:(NSString *)message;
@end

@implementation TGStorySettingsViewController

- (instancetype)init {
	__block __weak TGStorySettingsViewController *source = nil;
	self = [super initWithBuilder:^{ return TGStorySettingsScreenBuild(source); } style:TGStorySettingsScreenStyle()];
	if (!self)
		return nil;
	source = self;
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self loadCounts];
}

- (void)loadCounts {
	__weak TGStorySettingsViewController *weakSelf = self;
	[[TGClient shared] contactCloseFriendsWithCompletion:^(NSArray *users, TDError *error) {
		TGStorySettingsViewController *strongSelf = weakSelf;
		if (strongSelf == nil || error != nil)
			return;
		strongSelf.closeFriendsCount = (NSInteger)users.count;
		[strongSelf refreshScreen];
	}];
	[[TGClient shared] hiddenStoryPostersWithCompletion:^(NSArray *users, TDError *error) {
		TGStorySettingsViewController *strongSelf = weakSelf;
		if (strongSelf == nil || error != nil)
			return;
		strongSelf.hiddenCount = (NSInteger)users.count;
		[strongSelf refreshScreen];
	}];
	[[TGClient shared] storyNotificationExceptionsWithCompletion:^(NSArray *chats, TDError *error) {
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

- (NSString *)exceptionCountText {
	return [NSString stringWithFormat:@"%d", (int)self.exceptionCount];
}

- (NSString *)closeFriendsText {
	return [NSString stringWithFormat:@"%d", (int)self.closeFriendsCount];
}

- (NSString *)hiddenCountText {
	return [NSString stringWithFormat:@"%d", (int)self.hiddenCount];
}

- (BOOL)preloadOnNetwork:(NSString *)type {
	NSString *key = [TGAccountManager defaultsKey:[@"TGStoryPreload_" stringByAppendingString:type]];
	return [[NSUserDefaults standardUserDefaults] boolForKey:key];
}

- (BOOL)preloadOnMobile {
	return [self preloadOnNetwork:@"mobile"];
}

- (BOOL)preloadOnWifi {
	return [self preloadOnNetwork:@"wifi"];
}

- (void)setPreloadOnNetwork:(NSString *)type on:(BOOL)on completion:(void (^)(BOOL success))completion {
	NSString *key = [TGAccountManager defaultsKey:[@"TGStoryPreload_" stringByAppendingString:type]];
	[[NSUserDefaults standardUserDefaults] setBool:on forKey:key];
	[[NSUserDefaults standardUserDefaults] synchronize];
	[[TGClient shared] setStoryPreloading:on
								onNetwork:type
							   completion:^(TDError *error) {
		if (error) {
			[[NSUserDefaults standardUserDefaults] setBool:!on forKey:key];
			[[NSUserDefaults standardUserDefaults] synchronize];
		}
		completion(!error);
	}];
}

- (void)setPreloadOnMobile:(BOOL)on completion:(void (^)(BOOL success))completion {
	[self setPreloadOnNetwork:@"mobile" on:on completion:completion];
}

- (void)setPreloadOnWifi:(BOOL)on completion:(void (^)(BOOL success))completion {
	[self setPreloadOnNetwork:@"wifi" on:on completion:completion];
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
						 NSString *previousSource = [[NSUserDefaults standardUserDefaults] stringForKey:defaultsKey];
						 [[NSUserDefaults standardUserDefaults] setObject:source forKey:defaultsKey];
						 [[NSUserDefaults standardUserDefaults] synchronize];
						 [strongSelf refreshScreen];
						 [[TGClient shared] setStoryReactionNotificationSource:source
																	 completion:^(TDError *error) {
							 if (error == nil)
								 return;
							 TGStorySettingsViewController *innerSelf = weakSelf;
							 if (!innerSelf)
								 return;
							 [[NSUserDefaults standardUserDefaults] setObject:previousSource forKey:defaultsKey];
							 [[NSUserDefaults standardUserDefaults] synchronize];
							 [innerSelf refreshScreen];
							 [innerSelf showMessage:TGStr_Toast_CouldNotChangeReactionNotifications()];
						 }];
					 }
						  target:self];
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1) inView:self.view];
}

- (void)editCloseFriends {
	__weak TGStorySettingsViewController *weakSelf = self;
	[[TGClient shared] contactCloseFriendsWithCompletion:^(NSArray *users, TDError *error) {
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
		for (NSDictionary *user in users) {
			if ([user isKindOfClass:[NSDictionary class]])
				[current addObject:[NSNumber numberWithLongLong:TGStoryChatId(user, @"id")]];
		}

		[TGStoryContactPicker presentFrom:strongSelf
									title:TGStr_PrivacySettings_LastSeenCloseFriends()
							  preselected:current
								   picked:^(NSArray *userIds) {
									   TGStorySettingsViewController *innerSelf = weakSelf;
									   if (innerSelf == nil || userIds == nil)
										   return;
									   [[TGClient shared] setCloseFriends:userIds completion:^(TDError *error) {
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
