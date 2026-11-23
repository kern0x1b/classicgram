#import "TGPrivacyController.h"
#import "TGPrivacyContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGTableOption.h"

@interface TGPrivacyController ()

@property (nonatomic, strong) id<TGPrivacyBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGPrivacyController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGPrivacyBridge>)bridge {
	__block __weak TGPrivacyController *controller = nil;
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
	__weak TGPrivacyController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGPrivacyController *strongSelf = weakSelf;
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
	TGPrivacyContent *content = [self.bridge content];
	NSInteger accountTtlDays = [self.bridge accountTtlDays];
	NSInteger autoDeleteSeconds = [self.bridge autoDeleteSeconds];
	NSString *loginEmailText = [self.bridge loginEmailText];
	NSString *passcodeText = [self.bridge passcodeText];
	NSString *twoStepText = [self.bridge twoStepText];
	__weak TGPrivacyController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Settings_PrivacySettings() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:TGStr_Privacy_SecuritySectionFooter()];
	[section1 addRow:[TGTableRow disclosureRowWithIdentifier:@"section1_row1" title:TGStr_Settings_BlockedUsers() detail:nil action:^{ [weakSelf.bridge openBlockedUsers]; [weakSelf refreshScreen]; }]];
	[section1 addRow:[TGTableRow disclosureRowWithIdentifier:@"section1_row2" title:TGStr_AuthSessions_LoggedInWithTelegram() detail:nil action:^{ [weakSelf.bridge openConnectedWebsites]; [weakSelf refreshScreen]; }]];
	[section1 addRow:[TGTableRow disclosureRowWithIdentifier:@"section1_row3" title:TGStr_PrivacySettings_Passcode() detail:passcodeText action:^{ [weakSelf.bridge openPasscode]; [weakSelf refreshScreen]; }]];
	[section1 addRow:[TGTableRow disclosureRowWithIdentifier:@"section1_row4" title:TGStr_PrivacySettings_TwoStepAuth() detail:twoStepText action:^{ [weakSelf.bridge openTwoStep]; [weakSelf refreshScreen]; }]];
	[section1 addRow:[TGTableRow choiceRowWithIdentifier:@"section1_row5" title:TGStr_PeerInfo_AutoremoveMessages() current:(NSInteger)autoDeleteSeconds options:@[ [TGTableOption optionWithTitle:TGStr_Autoremove_OptionOff() value:0], [TGTableOption optionWithTitle:TGStr_Privacy_AutoDelete_OneDay() value:86400], [TGTableOption optionWithTitle:TGStr_Privacy_AutoDelete_OneWeek() value:604800], [TGTableOption optionWithTitle:TGStr_Privacy_AutoDelete_OneMonth() value:2678400] ] choose:^(NSInteger value) { [weakSelf.bridge chooseAutoDelete:value]; }]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:nil footer:TGStr_PrivacySettings_LoginEmailSetupInfo()];
	[section2 addRow:[TGTableRow disclosureRowWithIdentifier:@"section2_row1" title:TGStr_PrivacySettings_LoginEmail() detail:loginEmailText action:^{ [weakSelf.bridge startLoginEmail]; [weakSelf refreshScreen]; }]];
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:TGStr_PrivacySettings_PrivacyTitle() footer:TGStr_Privacy_WhoMaySeeAndReachYou()];
	for (id<TGPrivacyItem> item in content.rows) {
	    if (item.isRule) [section3 addRow:[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"section3_%@", item.identifier] title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.isNewChats) [section3 addRow:[[[TGTableRow choiceRowWithIdentifier:[NSString stringWithFormat:@"section3_%@", item.identifier] title:item.title current:(NSInteger)item.current options:@[ [TGTableOption optionWithTitle:TGStr_PrivacySettings_LastSeenEverybody() value:1], [TGTableOption optionWithTitle:TGStr_PrivacySettings_LastSeenContacts() value:0] ] choose:^(NSInteger value) { [weakSelf.bridge applyNewChatsFromEverybody:value]; }] withDetail:item.detail] enabledWhen:item.enabled]];
	    if (item.isReadDate) [section3 addRow:[[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"section3_%@", item.identifier] title:item.title on:item.on changed:^(BOOL on) { [weakSelf.bridge applyReadDateShown:on]; }] enabledWhen:item.enabled]];
	    if (item.isCloseFriends) [section3 addRow:[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"section3_%@", item.identifier] title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.isHiddenStories) [section3 addRow:[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"section3_%@", item.identifier] title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.isSensitive) [section3 addRow:[[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"section3_%@", item.identifier] title:item.title on:item.on changed:^(BOOL on) { [weakSelf.bridge setSensitiveContent:on]; }] enabledWhen:item.enabled]];
	}
	[screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"section4" header:nil footer:TGStr_PrivacySettings_DeleteAccountHelp()];
	[section4 addRow:[TGTableRow choiceRowWithIdentifier:@"section4_row1" title:TGStr_PrivacySettings_DeleteAccountIfAwayFor() current:(NSInteger)accountTtlDays options:@[ [TGTableOption optionWithTitle:TGStr_Privacy_AutoDelete_OneMonth() value:30], [TGTableOption optionWithTitle:TGStr_Privacy_AccountTtl_ThreeMonths() value:90], [TGTableOption optionWithTitle:TGStr_Privacy_AccountTtl_SixMonths() value:180], [TGTableOption optionWithTitle:TGStr_Privacy_AccountTtl_OneYear() value:365] ] choose:^(NSInteger value) { [weakSelf.bridge chooseAccountTtl:value]; }]];
	[section4 addRow:[TGTableRow destructiveRowWithIdentifier:@"section4_row2" title:TGStr_DeleteAccount_DeleteNowTitle() enabled:YES action:^{ [weakSelf.bridge confirmAccountDeletion]; [weakSelf refreshScreen]; }]];
	[screen addSection:section4];
	return screen;
}

@end
