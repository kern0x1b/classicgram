#import "TGNotificationSettingsViewController.h"
#import "TGSettingsErrorAlert.h"
#import "TGNotificationsListBridge.h"
#import "TGNotificationsModels.h"
#import "TGNotificationsFields.h"
#import "TGNotificationCatalog.h"
#import "TDLib.h"
#import "TGFriendlyError.h"
#import "TGComplaintAlert.h"
#import "TGNetworkDerivation.h"
#import "TGClient+Notifications.h"
#import "TGNotificationExceptionsViewController.h"
#import "TGNotificationScope.h"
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
#import "TGStrings.h"
#import "RootViewController.h"
#import "TGAccountManager.h"
#import "TGReactionService.h"

static NSString *const TGSettingsContactRegisteredOption =
	@"disable_contact_registered_notifications";

static NSArray *TGNotificationRowKinds(NSInteger index) {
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

@interface TGNotificationSettingsViewController () <TGNotificationsListHandler>

@property (nonatomic, strong) TGNotificationsListBridge *list;
@property (nonatomic, strong) NSMutableDictionary *scopeSettings;
@property (nonatomic, strong) NSMutableDictionary *exceptionCounts;
@property (nonatomic, strong) NSNumber *storiesExceptionCount;
@property (nonatomic, assign) BOOL contactRegisteredMuted;
@property (nonatomic, strong) NSNumber *savedSoundCount;
@property (nonatomic, assign) BOOL savedSoundsFailed;
@property (nonatomic, strong) TGReactionNotificationDraft *reactionDraft;
@property (nonatomic, assign) NSUInteger reactionSettingsWriteGeneration;
@property (nonatomic, strong) id notificationUpdateObserverToken;

@end

@implementation TGNotificationSettingsViewController

- (instancetype)init {
	TGNotificationsListBridge *list = [[TGNotificationsListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	self.list = list;
	list.handler = self;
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

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	[self loadNotificationsPage];
	completion(nil);
}

- (NSDictionary *)rowWithId:(NSString *)identifier title:(NSString *)title detail:(NSString *)detail
	isSwitch:(BOOL)isSwitch isDisclosure:(BOOL)isDisclosure source:(BOOL)isSource poll:(BOOL)isPoll
	value:(BOOL)value current:(NSInteger)current {
	return @{@"id" : identifier ?: @"", @"title" : title ?: @"", @"detail" : detail ?: @"",
		@"value" : @(value), @"isSwitch" : @(isSwitch), @"isDisclosure" : @(isDisclosure),
		@"isSource" : @(isSource), @"isPoll" : @(isPoll), @"choiceCurrent" : @(current)};
}

- (NSArray *)scopeModelsForIndex:(NSInteger)index {
	NSNumber *scopeKind = TGNotificationScopeKinds()[index];
	TGScopeNotificationDraft *draft = [TGScopeNotificationDraft draftFromSettings:self.scopeSettings[scopeKind]];
	NSMutableArray *models = [NSMutableArray array];
	for (NSString *kind in TGNotificationRowKinds(index)) {
		NSString *identifier = [NSString stringWithFormat:@"%@.%@", TGNotificationScopeName(scopeKind.integerValue), kind];
		if ([kind isEqualToString:@"exceptions"]) {
			NSNumber *count = self.exceptionCounts[scopeKind];
			[models addObject:[self rowWithId:identifier title:TGStr_Notifications_MessageNotificationsExceptions()
				detail:count ? [count stringValue] : nil isSwitch:NO isDisclosure:YES source:NO poll:NO value:NO current:0]];
			continue;
		}
		if (!draft)
			continue;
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
		[models addObject:[self rowWithId:identifier title:title detail:nil isSwitch:YES isDisclosure:NO
			source:NO poll:NO value:on current:0]];
	}
	return models;
}

- (NSInteger)choiceIndexForName:(NSString *)name {
	NSUInteger index = [TGNotificationReactionSources() indexOfObject:name];
	return index == NSNotFound ? 0 : (NSInteger)index;
}

- (NSArray *)reactionModels {
	NSString *messageName = [TGReactionNotificationDraft nameForSourceKind:self.reactionDraft.messageSource];
	NSString *pollName = [TGReactionNotificationDraft nameForSourceKind:self.reactionDraft.pollVoteSource];
	return @[
		[self rowWithId:@"reactions.source" title:TGStr_Notifications_Reactions()
			detail:TGNotificationReactionSourceTitle(messageName) isSwitch:NO isDisclosure:NO source:YES poll:NO
			value:NO current:[self choiceIndexForName:messageName]],
		[self rowWithId:@"reactions.poll" title:TGStr_Settings_NotifyAboutPollVotes()
			detail:TGNotificationReactionSourceTitle(pollName) isSwitch:NO isDisclosure:NO source:NO poll:YES
			value:NO current:[self choiceIndexForName:pollName]],
		[self rowWithId:@"reactions.preview" title:TGStr_Settings_ReactionPreview() detail:nil isSwitch:YES
			isDisclosure:NO source:NO poll:NO value:self.reactionDraft.showPreview current:0],
	];
}

- (NSArray *)storiesModels {
	NSNumber *count = self.storiesExceptionCount;
	return @[ [self rowWithId:@"stories.exceptions" title:TGStr_Notifications_StoriesTitle()
		detail:count ? [count stringValue] : nil isSwitch:NO isDisclosure:YES source:NO poll:NO value:NO current:0] ];
}

- (NSArray *)contactModels {
	return @[ [self rowWithId:@"contacts.joined" title:TGStr_NotificationSettings_ContactJoined() detail:nil
		isSwitch:YES isDisclosure:NO source:NO poll:NO value:!self.contactRegisteredMuted current:0] ];
}

- (NSString *)savedSoundsDetail {
	if (self.savedSoundsFailed)
		return TGStr_Notifications_SavedSoundsLoadFailed();
	if (!self.savedSoundCount)
		return @"";
	return [self.savedSoundCount stringValue];
}

- (NSArray *)soundModels {
	return @[
		[self rowWithId:@"sounds.tone" title:TGStr_Notifications_TextTone()
			detail:[TGNotificationTone nameForToneId:[TGNotificationTone selectedToneId]]
			isSwitch:NO isDisclosure:YES source:NO poll:NO value:NO current:0],
		[self rowWithId:@"sounds.alert_tones" title:TGStr_Notifications_AlertTones()
			detail:[self savedSoundsDetail] isSwitch:NO isDisclosure:YES source:NO poll:NO value:NO current:0],
	];
}

- (NSArray *)badgeModels {
	return @[
		[self rowWithId:@"badge.counts_messages" title:TGStr_Notifications_Badge_CountUnreadMessages() detail:nil
			isSwitch:YES isDisclosure:NO source:NO poll:NO value:![TGPreferences badgeCountsUnreadChats] current:0],
		[self rowWithId:@"badge.includes_muted" title:TGStr_Notifications_Badge_IncludeMutedChats() detail:nil
			isSwitch:YES isDisclosure:NO source:NO poll:NO value:[TGPreferences badgeIncludesMuted] current:0],
	];
}

- (NSArray *)inAppModels {
	NSArray *titles = @[ TGStr_Notifications_InAppSounds(),
		TGStr_Notifications_InAppVibrate(),
		TGStr_Notifications_InAppPreview() ];
	NSArray *identifiers = @[ @"in_app.TGInAppSounds", @"in_app.TGInAppVibrate", @"in_app.TGInAppPreview" ];
	NSArray *values = @[ @([TGPreferences inAppSoundsEnabled]),
		@([TGPreferences inAppVibrateEnabled]),
		@([TGPreferences inAppPreviewEnabled]) ];
	NSMutableArray *models = [NSMutableArray array];
	for (NSUInteger i = 0; i < titles.count; i++) {
		[models addObject:[self rowWithId:identifiers[i] title:titles[i] detail:nil isSwitch:YES
			isDisclosure:NO source:NO poll:NO value:[values[i] boolValue] current:0]];
	}
	return models;
}

- (void)refreshForm {
	self.list.privateRowsModels = [self scopeModelsForIndex:0];
	self.list.groupRowsModels = [self scopeModelsForIndex:1];
	self.list.channelRowsModels = [self scopeModelsForIndex:2];
	self.list.reactionRowsModels = [self reactionModels];
	self.list.storiesRowsModels = [self storiesModels];
	self.list.contactRowsModels = [self contactModels];
	self.list.soundRowsModels = [self soundModels];
	self.list.badgeRowsModels = [self badgeModels];
	self.list.inAppRowsModels = [self inAppModels];
	[self refreshScreen];
}

- (void)loadModelsWithCompletion:(void (^)(TGNotificationsModels *container, NSError *error))completion {
	TGNotificationsModels *container = [[TGNotificationsModels alloc] init];
	container.privateRows = [self scopeModelsForIndex:0];
	container.groupRows = [self scopeModelsForIndex:1];
	container.channelRows = [self scopeModelsForIndex:2];
	container.reactionRows = [self reactionModels];
	container.storiesRows = [self storiesModels];
	container.contactRows = [self contactModels];
	container.soundRows = [self soundModels];
	container.badgeRows = [self badgeModels];
	container.inAppRows = [self inAppModels];
	completion(container, nil);
}

- (void)loadNotificationsPage {
	__weak typeof(self) weakSelf = self;
	self.reactionDraft = [TGReactionService reactionNotificationSettings];
	__block BOOL failureShown = NO;
	void (^reportLoadFailure)(NSString *, TDError *) = ^(NSString *what, TDError *error) {
		NSLog(@"notification settings: loading %@ failed: %@", what, error.message);
		if (failureShown)
			return;
		failureShown = YES;
		[TGSnackbar showInView:weakSelf.view
						  text:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())
					   seconds:3
					  onCommit:nil];
	};
	for (NSNumber *scopeKind in TGNotificationScopeKinds()) {
		TDNotificationSettingsScopeKind scope = scopeKind.integerValue;
		[TGSettingsService notificationSettingsForScope:scope completion:^(TDScopeNotificationSettings *settings, TDError *error) {
			if (!settings) {
				reportLoadFailure([NSString stringWithFormat:@"scope %@", TGNotificationScopeName(scope)], error);
				return;
			}
			weakSelf.scopeSettings[scopeKind] = settings;
			[weakSelf refreshForm];
		}];
		[TGSettingsService notificationExceptionsForScope:scope compareSound:YES completion:^(NSArray *chats, TDError *error) {
			if (error) {
				reportLoadFailure([NSString stringWithFormat:@"exceptions for %@", TGNotificationScopeName(scope)], error);
				return;
			}
			weakSelf.exceptionCounts[scopeKind] = @(chats.count);
			[weakSelf refreshForm];
		}];
	}
	[TGSettingsService storyNotificationExceptionsWithCompletion:^(NSArray *chats, TDError *error) {
		if (error != nil) {
			reportLoadFailure(@"story exceptions", error);
			return;
		}
		weakSelf.storiesExceptionCount = @(chats.count);
		[weakSelf refreshForm];
	}];
	[TGSettingsService optionNamed:TGSettingsContactRegisteredOption
						completion:^(TDOptionValue *value, TDError *error) {
							if (error)
								return;
							weakSelf.contactRegisteredMuted = [TGNetworkOptionNumber(value) boolValue];
							[weakSelf refreshForm];
						}];
	[self loadSavedSounds];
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
		[strongSelf refreshForm];
	}];
}

- (void)changeScope:(TDNotificationSettingsScopeKind)scope kind:(NSString *)kind on:(BOOL)on {
	NSNumber *scopeKey = @(scope);
	TDScopeNotificationSettings *previousSettings = self.scopeSettings[scopeKey];
	TGScopeNotificationDraft *draft = [TGScopeNotificationDraft draftFromSettings:previousSettings];
	if (!draft)
		return;
	TGNotificationScopeApply(draft, kind, on);
	self.scopeSettings[scopeKey] = [draft settings];

	__weak typeof(self) weakSelf = self;
	[TGSettingsService updateScope:scope edit:^(TGScopeNotificationDraft *current) {
		TGNotificationScopeApply(current, kind, on);
	} completion:^(TDError *error) {
		if (!error)
			return;
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.scopeSettings[scopeKey] = previousSettings;
		[strongSelf refreshForm];
		TGSettingsShowErrorAlert(TGStr_Settings_Error_NotificationsTitle(), nil);
	}];
	[self refreshForm];
}

- (void)applyScopeToggle:(NSDictionary *)model scope:(TDNotificationSettingsScopeKind)scope on:(BOOL)on {
	NSString *identifier = model[@"id"];
	NSArray *parts = [identifier isKindOfClass:[NSString class]] ? [identifier componentsSeparatedByString:@"."] : nil;
	if (parts.count != 2)
		return;
	[self changeScope:scope kind:parts[1] on:on];
}

- (void)setPrivateRowsModel:(NSDictionary *)model on:(BOOL)on {
	[self applyScopeToggle:model scope:TDNotificationSettingsScopeKindNotificationSettingsScopePrivateChats on:on];
}

- (void)setGroupRowsModel:(NSDictionary *)model on:(BOOL)on {
	[self applyScopeToggle:model scope:TDNotificationSettingsScopeKindNotificationSettingsScopeGroupChats on:on];
}

- (void)setChannelRowsModel:(NSDictionary *)model on:(BOOL)on {
	[self applyScopeToggle:model scope:TDNotificationSettingsScopeKindNotificationSettingsScopeChannelChats on:on];
}

- (void)selectPrivateRowsModel:(NSDictionary *)model {
	[self openExceptionsForScope:TDNotificationSettingsScopeKindNotificationSettingsScopePrivateChats];
}

- (void)selectGroupRowsModel:(NSDictionary *)model {
	[self openExceptionsForScope:TDNotificationSettingsScopeKindNotificationSettingsScopeGroupChats];
}

- (void)selectChannelRowsModel:(NSDictionary *)model {
	[self openExceptionsForScope:TDNotificationSettingsScopeKindNotificationSettingsScopeChannelChats];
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
		[strongSelf refreshForm];
		TGSettingsShowErrorAlert(TGStr_Settings_Error_ReactionNotificationsTitle(), nil);
	}];
	[self refreshForm];
}

- (void)setReactionSource:(NSInteger)value {
	if ((NSUInteger)value >= TGNotificationReactionSources().count)
		return;
	NSString *source = TGNotificationReactionSources()[(NSUInteger)value];
	[self editReactionDraft:^(TGReactionNotificationDraft *draft) {
		draft.messageSource = [TGReactionNotificationDraft sourceKindForName:source];
	}];
}

- (void)setPollVoteSource:(NSInteger)value {
	if ((NSUInteger)value >= TGNotificationReactionSources().count)
		return;
	NSString *source = TGNotificationReactionSources()[(NSUInteger)value];
	[self editReactionDraft:^(TGReactionNotificationDraft *draft) {
		draft.pollVoteSource = [TGReactionNotificationDraft sourceKindForName:source];
	}];
}

- (void)setReactionRowsModel:(NSDictionary *)model on:(BOOL)on {
	if (![model[@"id"] isEqualToString:@"reactions.preview"])
		return;
	[self editReactionDraft:^(TGReactionNotificationDraft *draft) {
		draft.showPreview = on;
	}];
}

- (void)selectStoriesRowsModel:(NSDictionary *)model {
	[self openStoriesExceptions];
}

- (void)setContactRowsModel:(NSDictionary *)model on:(BOOL)on {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService setOptionNamed:TGSettingsContactRegisteredOption
							   value:TGNetworkOptionBoolean(!on)
						  completion:^(__unused TDOk *ok, TDError *error) {
							  TGNotificationSettingsViewController *strongSelf = weakSelf;
							  if (error) {
								  TGPrivacyComplain(TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()));
								  [strongSelf refreshForm];
								  return;
							  }
							  strongSelf.contactRegisteredMuted = !on;
							  [strongSelf refreshForm];
						  }];
}

- (void)openNotificationTone {
	[self.navigationController pushViewController:[[TGNotificationToneController alloc] initWithBridge:[[TGNotificationToneScreenBridge alloc] init]] animated:YES];
}

- (void)openNotificationSounds {
	[self.navigationController pushViewController:[[TGNotificationSoundsViewController alloc] init] animated:YES];
}

- (void)selectSoundRowsModel:(NSDictionary *)model {
	if ([model[@"id"] isEqualToString:@"sounds.tone"])
		[self openNotificationTone];
	else if ([model[@"id"] isEqualToString:@"sounds.alert_tones"])
		[self openNotificationSounds];
}

- (void)updateUnreadBadge {
	if ([self.tabBarController isKindOfClass:[RootViewController class]])
		[(RootViewController *)self.tabBarController updateUnreadBadge];
}

- (void)setBadgeRowsModel:(NSDictionary *)model on:(BOOL)on {
	NSString *identifier = model[@"id"];
	if ([identifier isEqualToString:@"badge.counts_messages"]) {
		[TGPreferences setBadgeCountsUnreadChats:!on];
		[self updateUnreadBadge];
	} else if ([identifier isEqualToString:@"badge.includes_muted"]) {
		[TGPreferences setBadgeIncludesMuted:on];
		[self updateUnreadBadge];
	}
	[self refreshForm];
}

- (void)setInAppRowsModel:(NSDictionary *)model on:(BOOL)on {
	NSString *identifier = model[@"id"];
	if ([identifier isEqualToString:@"in_app.TGInAppSounds"])
		[TGPreferences setInAppSoundsEnabled:on];
	else if ([identifier isEqualToString:@"in_app.TGInAppVibrate"])
		[TGPreferences setInAppVibrateEnabled:on];
	else if ([identifier isEqualToString:@"in_app.TGInAppPreview"])
		[TGPreferences setInAppPreviewEnabled:on];
	[self refreshForm];
}

- (void)openExceptionsForScope:(TDNotificationSettingsScopeKind)scope {
	TGNotificationExceptionsViewController *next = [[TGNotificationExceptionsViewController alloc] initWithScope:scope];
	[self.navigationController pushViewController:next animated:YES];
}

- (void)openStoriesExceptions {
	TGNotificationExceptionsViewController *next = [[TGNotificationExceptionsViewController alloc] initWithStories];
	[self.navigationController pushViewController:next animated:YES];
}

- (void)resetAllNotificationsWithCompletion:(void (^)(BOOL success))completion {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService resetAllNotificationSettingsWithCompletion:^(TDError *error) {
		if (error) {
			completion(NO);
			return;
		}
		TGNotificationSettingsViewController *strongSelf = weakSelf;
		[strongSelf.scopeSettings removeAllObjects];
		[strongSelf.exceptionCounts removeAllObjects];
		strongSelf.storiesExceptionCount = nil;
		[strongSelf loadNotificationsPage];
		completion(YES);
	}];
}

@end
