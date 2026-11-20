#import "TGNotificationSettingsViewController.h"
#import "TGNotificationCatalog.h"
#import "TDLib.h"
#import "TGComplaintAlert.h"
#import "TGFriendlyError.h"
#import "TGNetworkDerivation.h"
#import "TGNotificationsScreen.h"
#import "TGActionSheet.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGClient+Notifications.h"
#import "TGNotificationExceptionsViewController.h"
#import "TGNotificationManager.h"
#import "TGNotificationTone.h"
#import "TGNotificationSoundsViewController.h"
#import "TGNotificationToneController.h"
#import "TGNotificationToneScreenBridge.h"
#import "TGPreferenceFlags.h"
#import "TGPreferences.h"
#import "TGReactionNotificationDraft.h"
#import "TGScopeNotificationDraft.h"
#import "TGSettingsService.h"
#import "TGSnackbar.h"
#import "TGStrings.h"
#import "TGTableRow.h"
#import "RootViewController.h"
#import "TGAccountManager.h"
#import "TGAlertView.h"
#import "TGReactionService.h"

static NSString *const TGSettingsContactRegisteredOption =
	@"disable_contact_registered_notifications";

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
	if (!source)
		return nil;
	NSUInteger index = [TGNotificationReactionSources() indexOfObject:source];
	if (index == NSNotFound)
		return nil;
	return TGNotificationReactionSourceTitles()[index];
}

static void TGNotificationScopeApply(TGScopeNotificationDraft *draft, NSString *kind, BOOL on) {
	if ([kind isEqualToString:@"alert"])
		draft.muteFor = on ? 0 : (int32_t)[TGSettingsService notificationMuteForever];
	else if ([kind isEqualToString:@"preview"])
		draft.showPreview = on;
	else if ([kind isEqualToString:@"pinned"])
		draft.disablePinnedMessageNotifications = !on;
	else if ([kind isEqualToString:@"mentions"])
		draft.disableMentionNotifications = !on;
}

@interface TGNotificationSettingsViewController () <TGNotificationsScreenSource, UIActionSheetDelegate, UIAlertViewDelegate>

@property (nonatomic, strong) NSMutableDictionary *scopeSettings;
@property (nonatomic, strong) NSMutableDictionary *exceptionCounts;
@property (nonatomic, assign) BOOL contactRegisteredMuted;
@property (nonatomic, strong) NSNumber *savedSoundCount;
@property (nonatomic, assign) BOOL savedSoundsFailed;
@property (nonatomic, strong) TGReactionNotificationDraft *reactionDraft;
@property (nonatomic, assign) NSUInteger reactionSettingsWriteGeneration;
@property (nonatomic, strong) id notificationUpdateObserverToken;

@end

@implementation TGNotificationSettingsViewController

- (instancetype)init {
	self = [super init];
	if (!self)
		return nil;
	_scopeSettings = [NSMutableDictionary dictionary];
	_exceptionCounts = [NSMutableDictionary dictionary];
	_reactionDraft = [TGReactionService reactionNotificationSettings];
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
	self.notificationUpdateObserverToken = [TGNotificationUpdate
		observeObject:nil
				queue:nil
				block:^(TGNotificationUpdatePayload *payload) {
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
	self.reactionDraft = [TGReactionService reactionNotificationSettings];
	for (NSString *scope in TGNotificationScopes()) {
		[TGSettingsService notificationSettingsForScope:scope completion:^(TDScopeNotificationSettings *settings, TDError *error) {
			(void)error;
			if (!settings)
				return;
			weakSelf.scopeSettings[scope] = settings;
			[weakSelf refreshScreen];
		}];
		[TGSettingsService notificationExceptionsForScope:scope compareSound:YES completion:^(NSArray *chats, TDError *error) {
			if (error)
				return;
			weakSelf.exceptionCounts[scope] = @(chats.count);
			[weakSelf refreshScreen];
		}];
	}
	[TGSettingsService storyNotificationExceptionsWithCompletion:^(NSArray *chats, TDError *error) {
		if (error != nil)
			return;
		weakSelf.exceptionCounts[TGSettingsStoriesExceptionsScope] =
			@(chats.count);
		[weakSelf refreshScreen];
	}];
	[TGSettingsService optionNamed:TGSettingsContactRegisteredOption
						completion:^(TDOptionValue *value, TDError *error) {
							if (error)
								return;
							weakSelf.contactRegisteredMuted = [TGNetworkOptionNumber(value) boolValue];
							[weakSelf refreshScreen];
						}];
	[self loadSavedSounds];
}

- (NSString *)savedSoundsDetail {
	if (self.savedSoundsFailed)
		return TGStr_Notifications_SavedSoundsLoadFailed();
	if (!self.savedSoundCount)
		return @"";
	return [self.savedSoundCount stringValue];
}

- (void)loadSavedSounds {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService savedNotificationSoundsWithCompletion:^(NSArray *sounds, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.savedSoundsFailed = error != nil;
		if (!error)
			strongSelf.savedSoundCount = @(sounds.count);
		[strongSelf refreshScreen];
	}];
}

- (NSArray *)scopeRowsForIndex:(NSInteger)index {
	__weak typeof(self) weakSelf = self;
	NSString *scope = TGNotificationScopes()[index];
	TGScopeNotificationDraft *draft = [TGScopeNotificationDraft draftFromSettings:self.scopeSettings[scope]];
	NSMutableArray *rows = [NSMutableArray array];
	for (NSString *kind in TGNotificationScopeKinds(index)) {
		NSString *identifier = [NSString stringWithFormat:@"%@.%@", scope, kind];
		BOOL isExceptions = [kind isEqualToString:@"exceptions"];
		if (!isExceptions && !draft)
			continue;
		TGTableRow *row = nil;
		if (isExceptions) {
			NSNumber *count = self.exceptionCounts[scope];
			row = [TGTableRow disclosureRowWithIdentifier:identifier
				title:TGStr_Notifications_MessageNotificationsExceptions()
				detail:count ? [count stringValue] : nil
				action:^{
					[weakSelf openExceptionsForScope:scope];
				}];
		} else {
			NSString *title = nil;
			BOOL on = NO;
			if ([kind isEqualToString:@"alert"]) {
				title = TGStr_Notifications_MessageNotificationsAlert();
				on = !draft.muted;
			} else if ([kind isEqualToString:@"preview"]) {
				title = TGStr_Notifications_MessageNotificationsPreview();
				on = draft.showPreview;
			} else if ([kind isEqualToString:@"pinned"]) {
				title = TGStr_Channel_AdminLogFilter_EventsPinned();
				on = !draft.disablePinnedMessageNotifications;
			} else {
				title = TGStr_Settings_Mentions();
				on = !draft.disableMentionNotifications;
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
	TDScopeNotificationSettings *previousSettings = self.scopeSettings[scope];
	TGScopeNotificationDraft *draft = [TGScopeNotificationDraft draftFromSettings:previousSettings];
	if (!draft)
		return;
	TGNotificationScopeApply(draft, kind, on);
	self.scopeSettings[scope] = [draft settings];

	__weak typeof(self) weakSelf = self;
	[TGSettingsService updateScope:scope edit:^(TGScopeNotificationDraft *current) {
		TGNotificationScopeApply(current, kind, on);
	} completion:^(TDError *error) {
		if (!error)
			return;
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.scopeSettings[scope] = previousSettings;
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
		detail:TGNotificationReactionSourceTitle([TGReactionNotificationDraft nameForSourceKind:self.reactionDraft.messageSource])
		action:^{
			[weakSelf showReactionSourceSheet];
		}];
	TGTableRow *poll = [TGTableRow disclosureRowWithIdentifier:@"reactions.poll"
		title:TGStr_Settings_NotifyAboutPollVotes()
		detail:TGNotificationReactionSourceTitle([TGReactionNotificationDraft nameForSourceKind:self.reactionDraft.pollVoteSource])
		action:^{
			[weakSelf showPollVoteSourceSheet];
		}];
	TGTableRow *preview = [TGTableRow switchRowWithIdentifier:@"reactions.preview"
		title:TGStr_Settings_ReactionPreview()
		on:self.reactionDraft.showPreview
		changed:^(BOOL isOn) {
			[weakSelf editReactionDraft:^(TGReactionNotificationDraft *draft) {
				draft.showPreview = isOn;
			}];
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

- (void)editReactionDraft:(void (^)(TGReactionNotificationDraft *draft))edit {
	TGReactionNotificationDraft *draft = [TGReactionNotificationDraft draftFromSettings:[self.reactionDraft settings]];
	edit(draft);
	TGReactionNotificationDraft *previous = self.reactionDraft;
	self.reactionDraft = draft;
	NSUInteger generation = ++self.reactionSettingsWriteGeneration;
	__weak typeof(self) weakSelf = self;
	[TGSettingsService setReactionNotificationsSource:[TGReactionNotificationDraft nameForSourceKind:draft.messageSource]
									   pollVoteSource:[TGReactionNotificationDraft nameForSourceKind:draft.pollVoteSource]
										  showPreview:draft.showPreview
										   completion:^(BOOL ok) {
		if (ok)
			return;
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (strongSelf.reactionSettingsWriteGeneration != generation)
			return;
		strongSelf.reactionDraft = previous;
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
	NSString *source = sources[index];
	if (sheet.tag == 141)
		[self editReactionDraft:^(TGReactionNotificationDraft *draft) {
			draft.messageSource = [TGReactionNotificationDraft sourceKindForName:source];
		}];
	else if (sheet.tag == 142)
		[self editReactionDraft:^(TGReactionNotificationDraft *draft) {
			draft.pollVoteSource = [TGReactionNotificationDraft sourceKindForName:source];
		}];
	[self refreshScreen];
}

- (NSArray *)storiesRows {
	__weak typeof(self) weakSelf = self;
	NSNumber *count = self.exceptionCounts[TGSettingsStoriesExceptionsScope];
	TGTableRow *row = [TGTableRow disclosureRowWithIdentifier:@"stories.exceptions"
		title:TGStr_Notifications_StoriesTitle()
		detail:count ? [count stringValue] : nil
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
			[TGSettingsService setOptionNamed:TGSettingsContactRegisteredOption
									   value:TGNetworkOptionBoolean(!isOn)
								  completion:^(__unused TDOk *ok, TDError *error) {
									  TGNotificationSettingsViewController *strongSelf = weakSelf;
									  if (error) {
										  TGPrivacyComplain(TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()));
										  [strongSelf refreshScreen];
										  return;
									  }
									  strongSelf.contactRegisteredMuted = !isOn;
								  }];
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
		detail:[TGNotificationTone nameForToneId:[TGNotificationTone selectedToneId]]
		action:^{
			[weakSelf openNotificationTone];
		}];
	TGTableRow *alertTones = [TGTableRow disclosureRowWithIdentifier:@"sounds.alert_tones"
		title:TGStr_Notifications_AlertTones()
		detail:[self savedSoundsDetail]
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
	[self.navigationController pushViewController:[[TGNotificationToneController alloc] initWithBridge:[[TGNotificationToneScreenBridge alloc] init]] animated:YES];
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
		on:![TGPreferences badgeCountsUnreadChats]
		changed:^(BOOL isOn) {
			[TGPreferences setBadgeCountsUnreadChats:!isOn];
			[weakSelf updateUnreadBadge];
		}];
	TGTableRow *includesMuted = [TGTableRow switchRowWithIdentifier:@"badge.includes_muted"
		title:TGStr_Notifications_Badge_IncludeMutedChats()
		on:[TGPreferences badgeIncludesMuted]
		changed:^(BOOL isOn) {
			[TGPreferences setBadgeIncludesMuted:isOn];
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
	NSArray *identifiers = @[ @"in_app.TGInAppSounds", @"in_app.TGInAppVibrate", @"in_app.TGInAppPreview" ];
	NSArray *values = @[ @([TGPreferences inAppSoundsEnabled]),
		@([TGPreferences inAppVibrateEnabled]),
		@([TGPreferences inAppPreviewEnabled]) ];
	NSMutableArray *rows = [NSMutableArray array];
	for (NSUInteger i = 0; i < titles.count; i++) {
		TGTableRow *row = [TGTableRow switchRowWithIdentifier:identifiers[i]
			title:titles[i]
			on:[values[i] boolValue]
			changed:^(BOOL isOn) {
				switch (i) {
					case 0:
						[TGPreferences setInAppSoundsEnabled:isOn];
						break;
					case 1:
						[TGPreferences setInAppVibrateEnabled:isOn];
						break;
					case 2:
						[TGPreferences setInAppPreviewEnabled:isOn];
						break;
				}
			}];
		[rows addObject:[row styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:NO]];
	}
	return rows;
}

- (void)confirmResetAllNotifications {
	TGAlertView *confirm = [[TGAlertView alloc]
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
	[TGSettingsService resetAllNotificationSettingsWithCompletion:^(TDError *error) {
		if (error)
			return;
		[weakSelf.scopeSettings removeAllObjects];
		[weakSelf.exceptionCounts removeAllObjects];
		[weakSelf loadNotificationsPage];
		[weakSelf refreshScreen];
	}];
}

@end
