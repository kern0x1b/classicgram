#import "TGNotificationsController.h"
#import "TGNotificationsContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGTableOption.h"

@interface TGNotificationsController ()

@property (nonatomic, strong) id<TGNotificationsBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGNotificationsController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGNotificationsBridge>)bridge {
	__block __weak TGNotificationsController *controller = nil;
	self = [super initWithBuilder:^{ return [controller buildScreen]; } style:TGTableStyleGrouped];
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
	__weak TGNotificationsController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGNotificationsController *strongSelf = weakSelf;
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
	TGNotificationsContent *content = [self.bridge content];
	__weak TGNotificationsController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Notifications_Title() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"private" header:TGStr_Notifications_MessageNotifications() footer:nil];
	for (id<TGNotificationsItem> item in content.privateRows) {
	    if (item.isSwitch) [section1 addRow:[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"private_%@", item.rowId] title:item.title on:item.value changed:^(BOOL on) { [weakSelf.bridge toggleItem:item on:on]; }]];
	    if (item.isDisclosure) [section1 addRow:[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"private_%@", item.rowId] title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"groups" header:TGStr_Notifications_GroupNotifications() footer:nil];
	for (id<TGNotificationsItem> item in content.groupRows) {
	    if (item.isSwitch) [section2 addRow:[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"groups_%@", item.rowId] title:item.title on:item.value changed:^(BOOL on) { [weakSelf.bridge toggleItem:item on:on]; }]];
	    if (item.isDisclosure) [section2 addRow:[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"groups_%@", item.rowId] title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"channels" header:TGStr_Notifications_ChannelNotifications() footer:nil];
	for (id<TGNotificationsItem> item in content.channelRows) {
	    if (item.isSwitch) [section3 addRow:[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"channels_%@", item.rowId] title:item.title on:item.value changed:^(BOOL on) { [weakSelf.bridge toggleItem:item on:on]; }]];
	    if (item.isDisclosure) [section3 addRow:[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"channels_%@", item.rowId] title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	[screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"reactions" header:TGStr_Notifications_Reactions_Title() footer:TGStr_Notifications_ReactionsSectionFooter()];
	for (id<TGNotificationsItem> item in content.reactionRows) {
	    if (item.isSource) [section4 addRow:[[TGTableRow choiceRowWithIdentifier:[NSString stringWithFormat:@"reactions_%@", item.rowId] title:item.title current:(NSInteger)item.choiceCurrent options:@[ [TGTableOption optionWithTitle:TGStr_PrivacySettings_LastSeenEverybody() value:0], [TGTableOption optionWithTitle:TGStr_PrivacySettings_LastSeenContacts() value:1], [TGTableOption optionWithTitle:TGStr_PrivacySettings_LastSeenNobody() value:2] ] choose:^(NSInteger value) { [weakSelf.bridge setReactionSource:value]; }] withChoiceTitle:TGStr_Notifications_Reactions_SheetTitleMessages()]];
	    if (item.isPoll) [section4 addRow:[[TGTableRow choiceRowWithIdentifier:[NSString stringWithFormat:@"reactions_%@", item.rowId] title:item.title current:(NSInteger)item.choiceCurrent options:@[ [TGTableOption optionWithTitle:TGStr_PrivacySettings_LastSeenEverybody() value:0], [TGTableOption optionWithTitle:TGStr_PrivacySettings_LastSeenContacts() value:1], [TGTableOption optionWithTitle:TGStr_PrivacySettings_LastSeenNobody() value:2] ] choose:^(NSInteger value) { [weakSelf.bridge setPollVoteSource:value]; }] withChoiceTitle:TGStr_Settings_NotifyAboutPollVotesFrom()]];
	    if (item.isSwitch) [section4 addRow:[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"reactions_%@", item.rowId] title:item.title on:item.value changed:^(BOOL on) { [weakSelf.bridge toggleItem:item on:on]; }]];
	}
	[screen addSection:section4];
	TGTableSection *section5 = [TGTableSection sectionWithIdentifier:@"stories" header:TGStr_Notifications_StoriesTitle() footer:nil];
	for (id<TGNotificationsItem> item in content.storiesRows) {
	    [section5 addRow:[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"stories_%@", item.rowId] title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	[screen addSection:section5];
	TGTableSection *section6 = [TGTableSection sectionWithIdentifier:@"contacts" header:TGStr_Contacts_Title() footer:TGStr_Notifications_ContactsSectionFooter()];
	for (id<TGNotificationsItem> item in content.contactRows) {
	    [section6 addRow:[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"contacts_%@", item.rowId] title:item.title on:item.value changed:^(BOOL on) { [weakSelf.bridge toggleItem:item on:on]; }]];
	}
	[screen addSection:section6];
	TGTableSection *section7 = [TGTableSection sectionWithIdentifier:@"sounds" header:TGStr_Notifications_SoundsSection() footer:TGStr_Notifications_SoundsSectionFooter()];
	for (id<TGNotificationsItem> item in content.soundRows) {
	    [section7 addRow:[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"sounds_%@", item.rowId] title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	[screen addSection:section7];
	TGTableSection *section8 = [TGTableSection sectionWithIdentifier:@"badge" header:TGStr_Notifications_Badge() footer:TGStr_Notifications_BadgeSectionFooter()];
	for (id<TGNotificationsItem> item in content.badgeRows) {
	    [section8 addRow:[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"badge_%@", item.rowId] title:item.title on:item.value changed:^(BOOL on) { [weakSelf.bridge toggleItem:item on:on]; }]];
	}
	[screen addSection:section8];
	TGTableSection *section9 = [TGTableSection sectionWithIdentifier:@"in_app" header:TGStr_Notifications_InAppNotifications() footer:TGStr_Notifications_InAppSectionFooter()];
	for (id<TGNotificationsItem> item in content.inAppRows) {
	    [section9 addRow:[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"in_app_%@", item.rowId] title:item.title on:item.value changed:^(BOOL on) { [weakSelf.bridge toggleItem:item on:on]; }]];
	}
	[screen addSection:section9];
	TGTableSection *section10 = [TGTableSection sectionWithIdentifier:@"reset" header:nil footer:TGStr_Notifications_ResetSectionFooter()];
	[section10 addRow:[TGTableRow destructiveRowWithIdentifier:@"reset" title:TGStr_Notifications_ResetAllNotifications() enabled:YES action:^{ [weakSelf.screen confirmWithTitle:TGStr_Notifications_ResetAllNotifications() message:TGStr_Notifications_ResetAllNotificationsText() button:TGStr_Notifications_Reset() perform:^{ [weakSelf.bridge resetAllNotificationsWithCompletion:^(BOOL success) { [weakSelf.screen finishRequestWithSuccess:success successPolicy:TGTableRequestPolicyReload failurePolicy:TGTableRequestPolicyNone errorText:nil]; }]; }]; }]];
	[screen addSection:section10];
	return screen;
}

@end
