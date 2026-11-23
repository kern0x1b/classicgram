#import "TGTwoStepController.h"
#import "TGTwoStepContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGTwoStepController ()

@property (nonatomic, strong) id<TGTwoStepBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGTwoStepController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGTwoStepBridge>)bridge {
	__block __weak TGTwoStepController *controller = nil;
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
	__weak TGTwoStepController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGTwoStepController *strongSelf = weakSelf;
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
	TGTwoStepContent *content = [self.bridge content];
	BOOL awaitingCancellableReset = [self.bridge awaitingCancellableReset];
	BOOL canStartReset = [self.bridge canStartReset];
	BOOL hasHint = [self.bridge hasHint];
	BOOL hasPassword = [self.bridge hasPassword];
	NSString *hint = [self.bridge hint];
	BOOL isLoading = [self.bridge isLoading];
	BOOL isUnset = [self.bridge isUnset];
	NSString *passwordStatusText = [self.bridge passwordStatusText];
	NSString *removalFooter = [self.bridge removalFooter];
	BOOL showsChangeEmail = [self.bridge showsChangeEmail];
	BOOL showsEmailCode = [self.bridge showsEmailCode];
	BOOL showsSetupEmail = [self.bridge showsSetupEmail];
	NSString *statusFooter = [self.bridge statusFooter];
	__weak TGTwoStepController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_PrivacySettings_TwoStepAuth() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:TGStr_TwoStepAuth_FooterLoading()];
	if (isLoading) [screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:nil footer:TGStr_TwoStepAuth_NoPasswordFooter()];
	[section2 addRow:[TGTableRow linkRowWithIdentifier:@"section2_row1" title:TGStr_TwoStepAuth_SetPassword() tone:TGTableRowToneAccent action:^{ [weakSelf.bridge startSetPassword]; [weakSelf refreshScreen]; }]];
	if (isUnset) [screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:nil footer:statusFooter];
	[section3 addRow:[TGTableRow valueRowWithIdentifier:@"section3_row1" title:TGStr_LoginPassword_PasswordPlaceholder() detail:passwordStatusText copyable:NO]];
	if (hasHint) [section3 addRow:[TGTableRow valueRowWithIdentifier:@"section3_row2" title:TGStr_TwoStepAuth_HintPlaceholder() detail:hint copyable:NO]];
	if (hasPassword) [screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"section4" header:nil footer:nil];
	[section4 addRow:[TGTableRow linkRowWithIdentifier:@"section4_row1" title:TGStr_TwoStepAuth_ChangePassword() tone:TGTableRowToneAccent action:^{ [weakSelf.bridge startChangePassword]; [weakSelf refreshScreen]; }]];
	if (showsEmailCode) [section4 addRow:[TGTableRow linkRowWithIdentifier:@"section4_row2" title:TGStr_TwoStepAuth_EnterEmailCode() tone:TGTableRowToneAccent action:^{ [weakSelf.bridge recoveryEmailPressed]; [weakSelf refreshScreen]; }]];
	if (showsChangeEmail) [section4 addRow:[TGTableRow linkRowWithIdentifier:@"section4_row3" title:TGStr_TwoStepAuth_ChangeEmail() tone:TGTableRowToneAccent action:^{ [weakSelf.bridge recoveryEmailPressed]; [weakSelf refreshScreen]; }]];
	if (showsSetupEmail) [section4 addRow:[TGTableRow linkRowWithIdentifier:@"section4_row4" title:TGStr_TwoStepAuth_SetupEmail() tone:TGTableRowToneAccent action:^{ [weakSelf.bridge recoveryEmailPressed]; [weakSelf refreshScreen]; }]];
	if (hasPassword) [screen addSection:section4];
	TGTableSection *section5 = [TGTableSection sectionWithIdentifier:@"section5" header:nil footer:removalFooter];
	[section5 addRow:[TGTableRow destructiveRowWithIdentifier:@"section5_row1" title:TGStr_TwoStepAuth_RemovePassword() enabled:YES action:^{ [weakSelf.bridge confirmDisablingPassword]; [weakSelf refreshScreen]; }]];
	if (awaitingCancellableReset) [section5 addRow:[TGTableRow linkRowWithIdentifier:@"section5_row2" title:TGStr_TwoStepAuth_CancelResetTitle() tone:TGTableRowToneAccent action:^{ [weakSelf.bridge resetRowPressed]; [weakSelf refreshScreen]; }]];
	if (canStartReset) [section5 addRow:[TGTableRow linkRowWithIdentifier:@"section5_row3" title:TGStr_TwoStepAuth_RecoveryUnavailableResetTitle() tone:TGTableRowToneDestructive action:^{ [weakSelf.bridge resetRowPressed]; [weakSelf refreshScreen]; }]];
	if (hasPassword) [screen addSection:section5];
	return screen;
}

@end
