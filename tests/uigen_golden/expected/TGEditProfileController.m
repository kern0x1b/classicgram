#import "TGEditProfileController.h"
#import "TGEditProfileContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGEditProfileHintData.h"

@interface TGEditProfileController ()

@property (nonatomic, strong) id<TGEditProfileBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGEditProfileController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGEditProfileBridge>)bridge {
	__block __weak TGEditProfileController *controller = nil;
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
	__weak TGEditProfileController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGEditProfileController *strongSelf = weakSelf;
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
	TGEditProfileContent *content = [self.bridge content];
	__weak TGEditProfileController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Settings_MyProfile() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_Conversation_LinkDialogSave();
	rightBarItem.action = ^{ [weakSelf.bridge save]; [weakSelf refreshScreen]; };
	rightBarItem.enabled = [self canSave];
	rightBarItem.bold = YES;
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	[section1 addRow:[[[[TGTableRow textRowWithIdentifier:@"section1_row1" title:nil text:content.firstName placeholder:TGStr_Login_InfoFirstNamePlaceholder() numeric:NO secure:NO changed:^(NSString *text) { [weakSelf.bridge setFirstName:text]; }] limitedToLength:64] fillingRow] returningToNext]];
	[section1 addRow:[[[[TGTableRow textRowWithIdentifier:@"section1_row2" title:nil text:content.lastName placeholder:TGStr_Login_InfoLastNamePlaceholder() numeric:NO secure:NO changed:^(NSString *text) { [weakSelf.bridge setLastName:text]; }] limitedToLength:64] fillingRow] returningToNext]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:nil footer:TGStr_EditProfile_UsernameFooter()];
	[section2 addRow:[[[[[[TGTableRow textRowWithIdentifier:@"section2_row1" title:nil text:content.username placeholder:TGStr_Profile_LabelUsername() numeric:NO secure:NO changed:^(NSString *text) { [weakSelf.bridge setUsername:text]; }] limitedToLength:32] fillingRow] sanitizedWith:TGTableTextSanitizerUsername] debouncedWithDelay:0.5 action:^{ [weakSelf.bridge checkTypedUsername]; [weakSelf refreshScreen]; }] returningToNext]];
	[section2 addRow:[TGTableRow componentRowWithIdentifier:@"section2_row2" height:26 data:[TGEditProfileHintData dataWithText:content.usernameHintText colour:content.usernameHintColour]]];
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:nil footer:TGStr_EditProfile_BioFooter()];
	[section3 addRow:[[[TGTableRow textRowWithIdentifier:@"section3_row1" title:nil text:content.bio placeholder:TGStr_Settings_About_PrivacyHelpEmpty() numeric:NO secure:NO changed:^(NSString *text) { [weakSelf.bridge setBio:text]; }] limitedToLength:content.bioLengthMax] fillingRow]];
	[screen addSection:section3];
	return screen;
}

@end
