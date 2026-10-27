#import "TGNotificationSettingsViewController.h"
#import "TGNotificationsScreen.h"
#import "TGActionSheet.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGClient+Notifications.h"
#import "TGInAppNotificationPreferences.h"
#import "TGNotificationExceptionsViewController.h"
#import "TGNotificationManager.h"
#import "TGNotificationSoundsViewController.h"
#import "TGNotificationToneViewController.h"
#import "TGPreferenceFlags.h"
#import "TGSettingsService.h"
#import "TGSnackbar.h"
#import "TGStrings.h"
#import "TGTableRow.h"
#import "RootViewController.h"
#import "TGAccountManager.h"

static NSString *const TGSettingsContactRegisteredOption =
	@"disable_contact_registered_notifications";

static NSString *TGSettingsReactionSourceKey(void) {
	return [TGAccountManager defaultsKey:@"TGReactionNotificationSource"];
}

static NSString *TGSettingsReactionPreviewKey(void) {
	return [TGAccountManager defaultsKey:@"TGReactionNotificationPreview"];
}

static NSString *TGSettingsPollVoteSourceKey(void) {
	return [TGAccountManager defaultsKey:@"TGPollVoteNotificationSource"];
}

static NSArray *TGNotificationScopes(void) {
	return @[ @"private", @"groups", @"channels" ];
}

static NSArray *TGNotificationScopeKinds(NSInteger index) {
	if (index == 1)
		return @[ @"alert", @"preview", @"pinned", @"mentions", @"exceptions" ];
	if (index == 2)
		return @[ @"alert", @"preview", @"pinned", @"exceptions" ];
	return @[ @"alert", @"preview", @"exceptions" ];
}

static NSArray *TGNotificationReactionSources(void) {
	return @[ @"all", @"contacts", @"none" ];
}

static NSArray *TGNotificationReactionSourceTitles(void) {
	return @[ TGStr_PrivacySettings_LastSeenEverybody(),
		TGStr_PrivacySettings_LastSeenContacts(),
		TGStr_PrivacySettings_LastSeenNobody() ];
}

static NSString *TGNotificationReactionSourceTitle(NSString *source) {
	NSUInteger index = [TGNotificationReactionSources() indexOfObject:source];
	if (index == NSNotFound)
		index = 1;
	return TGNotificationReactionSourceTitles()[index];
}

static NSString *TGNotificationReactionSource(void) {
	NSString *stored = [[NSUserDefaults standardUserDefaults]
		objectForKey:TGSettingsReactionSourceKey()];
	if ([stored isKindOfClass:[NSString class]] && [TGNotificationReactionSources() containsObject:stored])
		return stored;
	return @"contacts";
}

static NSString *TGNotificationPollVoteSource(void) {
	NSString *stored = [[NSUserDefaults standardUserDefaults]
		objectForKey:TGSettingsPollVoteSourceKey()];
	if ([stored isKindOfClass:[NSString class]] && [TGNotificationReactionSources() containsObject:stored])
		return stored;
	return @"contacts";
}

static BOOL TGNotificationReactionPreview(void) {
	NSNumber *stored = [[NSUserDefaults standardUserDefaults]
		objectForKey:TGSettingsReactionPreviewKey()];
	if (![stored isKindOfClass:[NSNumber class]])
		return YES;
	return [stored boolValue];
}

static NSDictionary *TGNotificationScopeChanges(NSString *kind, BOOL on) {
	if ([kind isEqualToString:@"alert"])
		return @{@"muteFor" : @(on ? 0 : [TGSettingsService notificationMuteForever])};
	if ([kind isEqualToString:@"preview"])
		return @{@"showPreview" : @(on)};
	if ([kind isEqualToString:@"pinned"])
		return @{@"disablePinnedMessageNotifications" : @(!on)};
	if ([kind isEqualToString:@"mentions"])
		return @{@"disableMentionNotifications" : @(!on)};
	return nil;
}

@interface TGNotificationSettingsViewController () <TGNotificationsScreenSource, UIActionSheetDelegate, UIAlertViewDelegate>

@property (nonatomic, strong) NSMutableDictionary *muted;
@property (nonatomic, strong) NSMutableDictionary *scopeSettings;
@property (nonatomic, strong) NSMutableDictionary *exceptionCounts;
@property (nonatomic, assign) BOOL contactRegisteredMuted;
@property (nonatomic, strong) NSArray *savedSounds;
@property (nonatomic, assign) BOOL savedSoundsLoaded;
@property (nonatomic, assign) NSUInteger reactionSettingsWriteGeneration;
@property (nonatomic, strong) id notificationUpdateObserverToken;

@end

@implementation TGNotificationSettingsViewController

- (instancetype)init {
	__block __weak TGNotificationSettingsViewController *source = nil;
	self = [super initWithBuilder:^{ return TGNotificationsScreenBuild(source); } style:TGNotificationsScreenStyle()];
	if (!self)
		return nil;
	source = self;
	_muted = [NSMutableDictionary dictionary];
	_scopeSettings = [NSMutableDictionary dictionary];
	_exceptionCounts = [NSMutableDictionary dictionary];
	_savedSounds = @[];
	return self;
}

- (void)dealloc {
	if (_notificationUpdateObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_notificationUpdateObserverToken];
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self loadNotificationsPage];
	__weak typeof(self) weakSelf = self;
	self.notificationUpdateObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGNotificationUpdateNotification
					object:nil
					 queue:nil
				usingBlock:^(NSNotification *note) {
					TGNotificationSettingsViewController *strongSelf = weakSelf;
					if (!strongSelf)
						return;
					if (!strongSelf.isViewLoaded || !strongSelf.view.window)
						return;
					[strongSelf loadNotificationsPage];
				}];
}

- (void)loadNotificationsPage {
	__weak typeof(self) weakSelf = self;
	for (NSString *scope in TGNotificationScopes()) {
		[TGSettingsService notificationSettingsForScope:scope completion:^(NSDictionary *settings) {
			if (![settings isKindOfClass:[NSDictionary class]])
				return;
			weakSelf.scopeSettings[scope] = settings;
			weakSelf.muted[scope] = @([settings[@"muted"] boolValue]);
			[weakSelf refreshScreen];
		}];
		[TGSettingsService notificationExceptionsForScope:scope compareSound:YES completion:^(NSArray *chats, BOOL failed) {
			if (failed)
				return;
			weakSelf.exceptionCounts[scope] =
				@([chats isKindOfClass:[NSArray class]] ? chats.count : 0);
			[weakSelf refreshScreen];
		}];
	}
	[TGSettingsService storyNotificationExceptionsWithCompletion:^(NSArray *chats, BOOL failed) {
		if (failed)
			return;
		weakSelf.exceptionCounts[TGSettingsStoriesExceptionsScope] =
			@([chats isKindOfClass:[NSArray class]] ? chats.count : 0);
		[weakSelf refreshScreen];
	}];
	[TGSettingsService optionNamed:TGSettingsContactRegisteredOption
						completion:^(id value) {
							weakSelf.contactRegisteredMuted = [value respondsToSelector:@selector(boolValue)]
								? [value boolValue]
								: NO;
							[weakSelf refreshScreen];
						}];
	[self loadSavedSounds];
}

- (void)loadSavedSounds {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService savedNotificationSoundsWithCompletion:^(NSArray *sounds) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.savedSounds = [sounds isKindOfClass:[NSArray class]] ? sounds : @[];
		strongSelf.savedSoundsLoaded = YES;
		[strongSelf refreshScreen];
	}];
}

- (NSDictionary *)settingsForScope:(NSString *)scope {
	NSDictionary *settings = self.scopeSettings[scope];
	return [settings isKindOfClass:[NSDictionary class]] ? settings : nil;
}

- (NSArray *)scopeRowsForIndex:(NSInteger)index {
	__weak typeof(self) weakSelf = self;
	NSString *scope = TGNotificationScopes()[index];
	NSDictionary *settings = [self settingsForScope:scope];
	NSMutableArray *rows = [NSMutableArray array];
	for (NSString *kind in TGNotificationScopeKinds(index)) {
		NSString *identifier = [NSString stringWithFormat:@"%@.%@", scope, kind];
		BOOL isExceptions = [kind isEqualToString:@"exceptions"];
		TGTableRow *row = nil;
		if (isExceptions) {
			NSNumber *count = self.exceptionCounts[scope];
			row = [TGTableRow disclosureRowWithIdentifier:identifier
				title:TGStr_Notifications_MessageNotificationsExceptions()
				detail:count ? [count stringValue] : @""
				action:^{
					[weakSelf openExceptionsForScope:scope];
				}];
		} else {
			NSString *title = nil;
			BOOL on = NO;
			if ([kind isEqualToString:@"alert"]) {
				title = TGStr_Notifications_MessageNotificationsAlert();
				on = ![settings[@"muted"] boolValue];
			} else if ([kind isEqualToString:@"preview"]) {
				title = TGStr_Notifications_MessageNotificationsPreview();
				on = [settings[@"showPreview"] boolValue];
			} else if ([kind isEqualToString:@"pinned"]) {
				title = TGStr_Channel_AdminLogFilter_EventsPinned();
				on = ![settings[@"disablePinnedMessageNotifications"] boolValue];
			} else {
				title = TGStr_Settings_Mentions();
				on = ![settings[@"disableMentionNotifications"] boolValue];
			}
			row = [TGTableRow switchRowWithIdentifier:identifier
				title:title
				on:on
				changed:^(BOOL isOn) {
					[weakSelf changeScope:scope kind:kind on:isOn];
				}];
		}
		[rows addObject:[row styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:isExceptions]];
	}
	return rows;
}

- (void)changeScope:(NSString *)scope kind:(NSString *)kind on:(BOOL)on {
	NSDictionary *changes = TGNotificationScopeChanges(kind, on);
	if (!changes)
		return;

	NSDictionary *previousSettings = self.scopeSettings[scope];
	NSNumber *previousMuted = self.muted[scope];

	NSMutableDictionary *merged = [NSMutableDictionary dictionary];
	if (previousSettings)
		[merged addEntriesFromDictionary:previousSettings];
	[merged addEntriesFromDictionary:changes];
	if ([kind isEqualToString:@"alert"]) {
		merged[@"muted"] = @(!on);
		self.muted[scope] = @(!on);
	}
	self.scopeSettings[scope] = merged;

	__weak typeof(self) weakSelf = self;
	[TGSettingsService updateScope:scope values:changes completion:^(BOOL ok) {
		if (ok)
			return;
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (previousSettings)
			strongSelf.scopeSettings[scope] = previousSettings;
		else
			[strongSelf.scopeSettings removeObjectForKey:scope];
		if (previousMuted)
			strongSelf.muted[scope] = previousMuted;
		else
			[strongSelf.muted removeObjectForKey:scope];
		[strongSelf refreshScreen];
		[TGSnackbar showInView:strongSelf.view
						   text:TGStr_Toast_CouldNotChangeNotificationSettings()
						seconds:2
					   onCommit:nil];
	}];
}

- (NSArray *)privateRows {
	return [self scopeRowsForIndex:0];
}

- (NSArray *)groupRows {
	return [self scopeRowsForIndex:1];
}

- (NSArray *)channelRows {
	return [self scopeRowsForIndex:2];
}

- (NSArray *)reactionRows {
	__weak typeof(self) weakSelf = self;
	TGTableRow *source = [TGTableRow disclosureRowWithIdentifier:@"reactions.source"
		title:TGStr_Notifications_Reactions()
		detail:TGNotificationReactionSourceTitle(TGNotificationReactionSource())
		action:^{
			[weakSelf showReactionSourceSheet];
		}];
	TGTableRow *poll = [TGTableRow disclosureRowWithIdentifier:@"reactions.poll"
		title:TGStr_Settings_NotifyAboutPollVotes()
		detail:TGNotificationReactionSourceTitle(TGNotificationPollVoteSource())
		action:^{
			[weakSelf showPollVoteSourceSheet];
		}];
	TGTableRow *preview = [TGTableRow switchRowWithIdentifier:@"reactions.preview"
		title:TGStr_Settings_ReactionPreview()
		on:TGNotificationReactionPreview()
		changed:^(BOOL isOn) {
			[weakSelf writeReactionSource:TGNotificationReactionSource()
				pollVoteSource:TGNotificationPollVoteSource()
				preview:isOn];
		}];
	return @[
		[source styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:YES],
		[poll styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:YES],
		[preview styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:NO]
	];
}

- (void)writeReactionSource:(NSString *)source
			 pollVoteSource:(NSString *)pollVoteSource
					preview:(BOOL)preview {
	NSString *previousSource = TGNotificationReactionSource();
	NSString *previousPollVoteSource = TGNotificationPollVoteSource();
	BOOL previousPreview = TGNotificationReactionPreview();

	[[NSUserDefaults standardUserDefaults] setObject:source
											  forKey:TGSettingsReactionSourceKey()];
	[[NSUserDefaults standardUserDefaults] setObject:pollVoteSource
											  forKey:TGSettingsPollVoteSourceKey()];
	[[NSUserDefaults standardUserDefaults] setObject:@(preview)
											  forKey:TGSettingsReactionPreviewKey()];
	[[NSUserDefaults standardUserDefaults] synchronize];

	NSUInteger generation = ++self.reactionSettingsWriteGeneration;
	__weak typeof(self) weakSelf = self;
	[TGSettingsService setReactionNotificationsSource:source
									   pollVoteSource:pollVoteSource
										  showPreview:preview
										   completion:^(BOOL ok) {
		if (ok)
			return;
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (strongSelf.reactionSettingsWriteGeneration != generation)
			return;
		[[NSUserDefaults standardUserDefaults] setObject:previousSource
												  forKey:TGSettingsReactionSourceKey()];
		[[NSUserDefaults standardUserDefaults] setObject:previousPollVoteSource
												  forKey:TGSettingsPollVoteSourceKey()];
		[[NSUserDefaults standardUserDefaults] setObject:@(previousPreview)
												  forKey:TGSettingsReactionPreviewKey()];
		[[NSUserDefaults standardUserDefaults] synchronize];
		[strongSelf refreshScreen];
		[TGSnackbar showInView:strongSelf.view
						   text:TGStr_Toast_CouldNotChangeReactionNotifications()
						seconds:2
					   onCommit:nil];
	}];
}

- (void)showReactionSourceSheet {
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGStr_Notifications_Reactions_SheetTitleMessages()
					  delegate:self
				   otherTitles:TGNotificationReactionSourceTitles()
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 141;
	[self showSheet:sheet forRowWithIdentifier:@"reactions.source"];
}

- (void)showPollVoteSourceSheet {
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGStr_Settings_NotifyAboutPollVotesFrom()
					  delegate:self
				   otherTitles:TGNotificationReactionSourceTitles()
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 142;
	[self showSheet:sheet forRowWithIdentifier:@"reactions.poll"];
}

- (void)showSheet:(UIActionSheet *)sheet forRowWithIdentifier:(NSString *)identifier {
	CGRect rect = [self rectForRowWithIdentifier:identifier];
	if (UI_USER_INTERFACE_IDIOM() != UIUserInterfaceIdiomPad) {
		[sheet tg_showFromRect:rect inView:self.tableView];
		return;
	}
	[sheet showFromRect:rect inView:self.tableView animated:YES];
}

- (void)actionSheet:(UIActionSheet *)sheet clickedButtonAtIndex:(NSInteger)index {
	if (index == sheet.cancelButtonIndex)
		return;
	NSArray *sources = TGNotificationReactionSources();
	if ((NSUInteger)index >= sources.count)
		return;
	if (sheet.tag == 141)
		[self writeReactionSource:sources[index]
				   pollVoteSource:TGNotificationPollVoteSource()
						  preview:TGNotificationReactionPreview()];
	else if (sheet.tag == 142)
		[self writeReactionSource:TGNotificationReactionSource()
				   pollVoteSource:sources[index]
						  preview:TGNotificationReactionPreview()];
	[self refreshScreen];
}

- (NSArray *)storiesRows {
	__weak typeof(self) weakSelf = self;
	NSNumber *count = self.exceptionCounts[TGSettingsStoriesExceptionsScope];
	TGTableRow *row = [TGTableRow disclosureRowWithIdentifier:@"stories.exceptions"
		title:TGStr_Notifications_StoriesTitle()
		detail:count ? [count stringValue] : @""
		action:^{
			[weakSelf openExceptionsForScope:TGSettingsStoriesExceptionsScope];
		}];
	return @[ [row styledWithTitleStyle:TGTableTextStyleBold17
		detailStyle:TGTableTextStyleSystem
		detailLines:1
		disclosed:YES] ];
}

- (NSArray *)contactRows {
	__weak typeof(self) weakSelf = self;
	TGTableRow *row = [TGTableRow switchRowWithIdentifier:@"contacts.joined"
		title:TGStr_NotificationSettings_ContactJoined()
		on:!self.contactRegisteredMuted
		changed:^(BOOL isOn) {
			weakSelf.contactRegisteredMuted = !isOn;
			[TGSettingsService setOptionNamed:TGSettingsContactRegisteredOption
										value:@(!isOn)
									isBoolean:YES];
		}];
	return @[ [row styledWithTitleStyle:TGTableTextStyleBold17
		detailStyle:TGTableTextStyleSystem
		detailLines:1
		disclosed:NO] ];
}

- (NSArray *)soundRows {
	__weak typeof(self) weakSelf = self;
	TGTableRow *tone = [TGTableRow disclosureRowWithIdentifier:@"sounds.tone"
		title:TGStr_Notifications_TextTone()
		detail:[TGNotificationManager nameForToneId:[TGNotificationManager selectedToneId]]
		action:^{
			[weakSelf openNotificationTone];
		}];
	NSNumber *count = self.savedSoundsLoaded ? @(self.savedSounds.count) : nil;
	TGTableRow *alertTones = [TGTableRow disclosureRowWithIdentifier:@"sounds.alert_tones"
		title:TGStr_Notifications_AlertTones()
		detail:count ? [count stringValue] : @""
		action:^{
			[weakSelf openNotificationSounds];
		}];
	return @[
		[tone styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:YES],
		[alertTones styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:YES]
	];
}

- (void)openNotificationTone {
	[self.navigationController pushViewController:[[TGNotificationToneViewController alloc] init] animated:YES];
}

- (void)openNotificationSounds {
	[self.navigationController pushViewController:[[TGNotificationSoundsViewController alloc] init] animated:YES];
}

- (void)openExceptionsForScope:(NSString *)scope {
	TGNotificationExceptionsViewController *next = [[TGNotificationExceptionsViewController alloc] initWithScope:scope];
	[self.navigationController pushViewController:next animated:YES];
}

- (void)updateUnreadBadge {
	if ([self.tabBarController isKindOfClass:[RootViewController class]])
		[(RootViewController *)self.tabBarController updateUnreadBadge];
}

- (NSArray *)badgeRows {
	__weak typeof(self) weakSelf = self;
	TGTableRow *countsMessages = [TGTableRow switchRowWithIdentifier:@"badge.counts_messages"
		title:TGStr_Notifications_Badge_CountUnreadMessages()
		on:![TGPreferenceFlags badgeCountsUnreadChats]
		changed:^(BOOL isOn) {
			[TGPreferenceFlags setBadgeCountsUnreadChats:!isOn];
			[weakSelf updateUnreadBadge];
		}];
	TGTableRow *includesMuted = [TGTableRow switchRowWithIdentifier:@"badge.includes_muted"
		title:TGStr_Notifications_Badge_IncludeMutedChats()
		on:[TGPreferenceFlags badgeIncludesMuted]
		changed:^(BOOL isOn) {
			[TGPreferenceFlags setBadgeIncludesMuted:isOn];
			[weakSelf updateUnreadBadge];
		}];
	return @[
		[countsMessages styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:NO],
		[includesMuted styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:NO]
	];
}

- (NSArray *)inAppRows {
	NSArray *titles = @[ TGStr_Notifications_InAppSounds(),
		TGStr_Notifications_InAppVibrate(),
		TGStr_Notifications_InAppPreview() ];
	NSArray *keys = @[ TGSettingsInAppSoundsKey, TGSettingsInAppVibrateKey, TGSettingsInAppPreviewKey ];
	NSArray *values = @[ @([TGInAppNotificationPreferences inAppSoundsEnabled]),
		@([TGInAppNotificationPreferences inAppVibrateEnabled]),
		@([TGInAppNotificationPreferences inAppPreviewEnabled]) ];
	NSMutableArray *rows = [NSMutableArray array];
	for (NSUInteger i = 0; i < keys.count; i++) {
		NSString *key = keys[i];
		TGTableRow *row = [TGTableRow switchRowWithIdentifier:[@"in_app." stringByAppendingString:key]
			title:titles[i]
			on:[values[i] boolValue]
			changed:^(BOOL isOn) {
				[[NSUserDefaults standardUserDefaults] setBool:isOn forKey:key];
				[[NSUserDefaults standardUserDefaults] synchronize];
			}];
		[rows addObject:[row styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:NO]];
	}
	return rows;
}

- (void)confirmResetAllNotifications {
	UIAlertView *confirm = [[UIAlertView alloc]
			initWithTitle:TGStr_Notifications_ResetAllNotifications()
				  message:TGStr_Notifications_ResetAllNotificationsText()
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_Notifications_Reset(), nil];
	confirm.tag = 404;
	[confirm show];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (buttonIndex == alertView.cancelButtonIndex)
		return;
	if (alertView.tag == 404)
		[self confirmedResetAllNotificationSettings];
}

- (void)confirmedResetAllNotificationSettings {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService resetAllNotificationSettingsWithCompletion:^(BOOL ok) {
		if (!ok)
			return;
		[weakSelf.scopeSettings removeAllObjects];
		[weakSelf.exceptionCounts removeAllObjects];
		[weakSelf loadNotificationsPage];
		[weakSelf refreshScreen];
	}];
}

@end
