#import "TGAccountSettingsController.h"
#import "TGAccountSettingsContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGAccountSettingsController ()

@property (nonatomic, strong) id<TGAccountSettingsBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGAccountSettingsController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGAccountSettingsBridge>)bridge {
	__block __weak TGAccountSettingsController *controller = nil;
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
	__weak TGAccountSettingsController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGAccountSettingsController *strongSelf = weakSelf;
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
	TGAccountSettingsContent *content = [self.bridge content];
	__weak TGAccountSettingsController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Settings_MyAccount() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"identity" header:nil footer:TGStr_Settings_PublicLinkFooter()];
	[section1 addRow:[[TGTableRow valueRowWithIdentifier:@"name" title:TGStr_Contacts_SortByName() detail:content.nameText copyable:NO] tappedWith:^{ [weakSelf.bridge nameTapped]; [weakSelf refreshScreen]; }]];
	[section1 addRow:[[TGTableRow valueRowWithIdentifier:@"phone" title:TGStr_Contacts_PhoneNumber() detail:content.phoneText copyable:NO] tappedWith:^{ [weakSelf.bridge phoneTapped]; [weakSelf refreshScreen]; }]];
	[section1 addRow:[[TGTableRow valueRowWithIdentifier:@"username" title:TGStr_Username_Title() detail:content.usernameText copyable:NO] tappedWith:^{ [weakSelf.bridge usernameTapped]; [weakSelf refreshScreen]; }]];
	[section1 addRow:[[TGTableRow valueRowWithIdentifier:@"public_link" title:TGStr_GroupInfo_PublicLink() detail:content.publicLinkText copyable:NO] tappedWith:^{ [weakSelf.bridge publicLinkTapped]; [weakSelf refreshScreen]; }]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"profile" header:TGStr_Settings_ProfileHeader() footer:nil];
	[section2 addRow:[[TGTableRow valueRowWithIdentifier:@"photos" title:TGStr_Settings_ProfilePhotos() detail:content.photosText copyable:NO] tappedWith:^{ [weakSelf.bridge photosTapped]; [weakSelf refreshScreen]; }]];
	[section2 addRow:[[TGTableRow valueRowWithIdentifier:@"birthday" title:TGStr_Settings_Birthday() detail:content.birthdayText copyable:NO] tappedWith:^{ [weakSelf.bridge birthdayTapped]; [weakSelf refreshScreen]; }]];
	[section2 addRow:[[TGTableRow valueRowWithIdentifier:@"personal_channel" title:TGStr_Settings_PersonalChannelItem() detail:content.personalChannelText copyable:NO] tappedWith:^{ [weakSelf.bridge personalChannelTapped]; [weakSelf refreshScreen]; }]];
	[section2 addRow:[TGTableRow disclosureRowWithIdentifier:@"colour" title:TGStr_NameColor_Title_Account() detail:content.colourText action:^{ [weakSelf.bridge colourTapped]; [weakSelf refreshScreen]; }]];
	[section2 addRow:[TGTableRow disclosureRowWithIdentifier:@"emoji_status" title:TGStr_Premium_EmojiStatus() detail:content.emojiStatusText action:^{ [weakSelf.bridge emojiStatusTapped]; [weakSelf refreshScreen]; }]];
	[section2 addRow:[TGTableRow disclosureRowWithIdentifier:@"profile_music" title:TGStr_Attachment_ProfileMusic() detail:nil action:^{ [weakSelf.bridge profileMusicTapped]; [weakSelf refreshScreen]; }]];
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"email" header:TGStr_CheckoutInfo_ReceiverInfoEmail() footer:TGStr_Settings_LoginEmailFooter()];
	[section3 addRow:[TGTableRow actionRowWithIdentifier:@"login_email" title:TGStr_PrivacySettings_LoginEmail() enabled:YES action:^{ [weakSelf.bridge loginEmailTapped]; [weakSelf refreshScreen]; }]];
	[section3 addRow:[TGTableRow actionRowWithIdentifier:@"verify_email" title:TGStr_LoginEmail_Title() enabled:YES action:^{ [weakSelf.bridge verifyEmailTapped]; [weakSelf refreshScreen]; }]];
	[screen addSection:section3];
	return screen;
}

@end
