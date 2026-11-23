#import "TGRootController.h"
#import "TGRootContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGTableProfileHeaderData.h"

@interface TGRootController ()

@property (nonatomic, strong) id<TGRootBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGRootController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGRootBridge>)bridge {
	__block __weak TGRootController *controller = nil;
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
	__weak TGRootController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGRootController *strongSelf = weakSelf;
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
	TGRootContent *content = [self.bridge content];
	NSString *connectionStatus = [self.bridge connectionStatus];
	NSString *displayName = [self.bridge displayName];
	NSString *premiumSummary = [self.bridge premiumSummary];
	id profileAvatar = [self.bridge profileAvatar];
	NSString *proxyDetail = [self.bridge proxyDetail];
	BOOL showsLogout = [self.bridge showsLogout];
	BOOL showsStories = [self.bridge showsStories];
	BOOL showsSuggestions = [self.bridge showsSuggestions];
	NSString *versionFooter = [self.bridge versionFooter];
	__weak TGRootController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Settings_Title() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	screen.tableHeaderSlotData = [TGTableProfileHeaderData dataWithName:displayName status:connectionStatus avatar:profileAvatar];
	screen.tableHeaderSlotHeight = 86;
	screen.editable = YES;
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"suggestions" header:nil footer:nil];
	for (id<TGRootItem> item in content.suggestionRows) {
	    [section1 addRow:[[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"suggestions_%@", item.key] title:item.title subtitle:item.subtitle action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleDefault detailStyle:TGTableTextStyleDefault detailLines:2 disclosed:NO] dismissedWith:^{ [weakSelf.bridge dismissItem:item]; }]];
	}
	if (showsSuggestions) [screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"photo" header:nil footer:nil];
	section2.editingHeaderGap = 18;
	[section2 addRow:[TGTableRow actionRowWithIdentifier:@"photo" title:TGStr_Settings_SetProfilePhoto() enabled:YES action:^{ [weakSelf.bridge changeProfilePhoto]; [weakSelf refreshScreen]; }]];
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"accounts" header:nil footer:nil];
	for (id<TGRootItem> item in content.accountRows) {
	    if (item.isAccount) [section3 addRow:[[[[TGTableRow avatarRowWithIdentifier:[NSString stringWithFormat:@"accounts_%@", item.key] title:item.title subtitle:item.subtitle userId:item.userId action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] checkedWhen:item.current] withUnreadBadge:(NSInteger)item.unread] removableWhen:item.removable title:TGStr_Settings_Logout() action:^{ [weakSelf.bridge removeItem:item]; }]];
	    if (item.isLink) [section3 addRow:[TGTableRow linkRowWithIdentifier:[NSString stringWithFormat:@"accounts_%@", item.key] title:TGStr_Settings_AddAccount() tone:TGTableRowToneAccent action:^{ [weakSelf.bridge addAccount]; [weakSelf refreshScreen]; }]];
	}
	[screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"profile" header:nil footer:nil];
	[section4 addRow:[TGTableRow disclosureRowWithIdentifier:@"my_profile" title:TGStr_Settings_MyProfile() detail:nil action:^{ [weakSelf.bridge openMyProfile]; [weakSelf refreshScreen]; }]];
	[section4 addRow:[TGTableRow disclosureRowWithIdentifier:@"my_account" title:TGStr_Settings_MyAccount() detail:nil action:^{ [weakSelf.bridge openMyAccount]; [weakSelf refreshScreen]; }]];
	[screen addSection:section4];
	TGTableSection *section5 = [TGTableSection sectionWithIdentifier:@"proxy" header:nil footer:nil];
	[section5 addRow:[TGTableRow disclosureRowWithIdentifier:@"proxy" title:TGStr_SocksProxySetup_Title() detail:proxyDetail action:^{ [weakSelf.bridge openProxy]; [weakSelf refreshScreen]; }]];
	[screen addSection:section5];
	TGTableSection *section6 = [TGTableSection sectionWithIdentifier:@"shortcuts" header:nil footer:nil];
	[section6 addRow:[TGTableRow disclosureRowWithIdentifier:@"saved_messages" title:TGStr_Settings_SavedMessages() detail:nil action:^{ [weakSelf.bridge openSavedMessages]; [weakSelf refreshScreen]; }]];
	[section6 addRow:[TGTableRow disclosureRowWithIdentifier:@"message_tags" title:TGStr_Premium_MessageTags() detail:nil action:^{ [weakSelf.bridge openMessageTags]; [weakSelf refreshScreen]; }]];
	[section6 addRow:[TGTableRow disclosureRowWithIdentifier:@"recent_calls" title:TGStr_CallSettings_RecentCalls() detail:nil action:^{ [weakSelf.bridge openRecentCalls]; [weakSelf refreshScreen]; }]];
	[section6 addRow:[TGTableRow disclosureRowWithIdentifier:@"devices" title:TGStr_Settings_Devices() detail:nil action:^{ [weakSelf.bridge openDevices]; [weakSelf refreshScreen]; }]];
	[section6 addRow:[TGTableRow disclosureRowWithIdentifier:@"chat_folders" title:TGStr_Settings_ChatFolders() detail:nil action:^{ [weakSelf.bridge openChatFolders]; [weakSelf refreshScreen]; }]];
	if (showsStories) [section6 addRow:[TGTableRow disclosureRowWithIdentifier:@"my_stories" title:TGStr_Settings_MyStories() detail:nil action:^{ [weakSelf.bridge openMyStories]; [weakSelf refreshScreen]; }]];
	[screen addSection:section6];
	TGTableSection *section7 = [TGTableSection sectionWithIdentifier:@"advanced" header:nil footer:nil];
	[section7 addRow:[TGTableRow disclosureRowWithIdentifier:@"notifications" title:TGStr_Settings_NotificationsAndSounds() detail:nil action:^{ [weakSelf.bridge openNotifications]; [weakSelf refreshScreen]; }]];
	[section7 addRow:[TGTableRow disclosureRowWithIdentifier:@"privacy" title:TGStr_Settings_PrivacySettings() detail:nil action:^{ [weakSelf.bridge openPrivacy]; [weakSelf refreshScreen]; }]];
	[section7 addRow:[TGTableRow disclosureRowWithIdentifier:@"data" title:TGStr_Settings_ChatSettings() detail:nil action:^{ [weakSelf.bridge openData]; [weakSelf refreshScreen]; }]];
	[section7 addRow:[TGTableRow disclosureRowWithIdentifier:@"appearance" title:TGStr_Settings_Appearance() detail:nil action:^{ [weakSelf.bridge openAppearance]; [weakSelf refreshScreen]; }]];
	[section7 addRow:[TGTableRow disclosureRowWithIdentifier:@"language" title:TGStr_Settings_AppLanguage() detail:nil action:^{ [weakSelf.bridge openAppLanguage]; [weakSelf refreshScreen]; }]];
	[screen addSection:section7];
	TGTableSection *section8 = [TGTableSection sectionWithIdentifier:@"payment" header:nil footer:nil];
	[section8 addRow:[TGTableRow disclosureRowWithIdentifier:@"premium" title:TGStr_Settings_Premium() detail:premiumSummary action:^{ [weakSelf.bridge openPremium]; [weakSelf refreshScreen]; }]];
	[section8 addRow:[TGTableRow disclosureRowWithIdentifier:@"stars" title:TGStr_Stars_Intro_Title() detail:nil action:^{ [weakSelf.bridge openStars]; [weakSelf refreshScreen]; }]];
	[screen addSection:section8];
	TGTableSection *section9 = [TGTableSection sectionWithIdentifier:@"extra" header:nil footer:nil];
	[section9 addRow:[TGTableRow disclosureRowWithIdentifier:@"verify_accounts" title:TGStr_PeerInfo_VerifyAccounts() detail:nil action:^{ [weakSelf.bridge openVerifiedAccounts]; [weakSelf refreshScreen]; }]];
	[section9 addRow:[TGTableRow disclosureRowWithIdentifier:@"public_posts" title:TGStr_DialogList_SearchSectionPublicPosts() detail:nil action:^{ [weakSelf.bridge openPublicPostSearch]; [weakSelf refreshScreen]; }]];
	[screen addSection:section9];
	TGTableSection *section10 = [TGTableSection sectionWithIdentifier:@"help" header:nil footer:versionFooter];
	[section10 addRow:[TGTableRow disclosureRowWithIdentifier:@"support" title:TGStr_Settings_Support() detail:nil action:^{ [weakSelf.bridge openSupport]; [weakSelf refreshScreen]; }]];
	[section10 addRow:[TGTableRow disclosureRowWithIdentifier:@"faq" title:TGStr_Settings_FAQ() detail:nil action:^{ [weakSelf.bridge openFAQ]; [weakSelf refreshScreen]; }]];
	[section10 addRow:[TGTableRow disclosureRowWithIdentifier:@"privacy_policy" title:TGStr_Permissions_PrivacyPolicy() detail:nil action:^{ [weakSelf.bridge openPrivacyPolicy]; [weakSelf refreshScreen]; }]];
	[screen addSection:section10];
	TGTableSection *section11 = [TGTableSection sectionWithIdentifier:@"logout" header:nil footer:nil];
	[section11 addRow:[TGTableRow destructiveRowWithIdentifier:@"logout" title:TGStr_Settings_Logout() enabled:YES action:^{ [weakSelf.bridge confirmLogout]; [weakSelf refreshScreen]; }]];
	if (showsLogout) [screen addSection:section11];
	return screen;
}

@end
