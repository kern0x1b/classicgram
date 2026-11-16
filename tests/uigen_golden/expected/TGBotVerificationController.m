#import "TGBotVerificationController.h"
#import "TGBotVerificationContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGBotVerificationController ()

@property (nonatomic, strong) id<TGBotVerificationBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGBotVerificationController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGBotVerificationBridge>)bridge {
	__block __weak TGBotVerificationController *controller = nil;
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
	__weak TGBotVerificationController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGBotVerificationController *strongSelf = weakSelf;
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
	TGBotVerificationContent *content = [self.bridge content];
	__weak TGBotVerificationController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_BotVerification_ChooseChat() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:TGStr_BotVerification_ChooseBotInfo()];
	[section1 overrideUntitledHeaderHeight:0];
	[section1 addRow:[TGTableRow disclosureRowWithIdentifier:@"section1_row1" title:TGStr_ChatbotSetup_BotSearchPlaceholder() detail:content.botNameText action:^{ [weakSelf.bridge askForBotUsername]; [weakSelf refreshScreen]; }]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:nil footer:nil];
	[section2 overrideUntitledHeaderHeight:0];
	[section2 overrideUntitledFooterHeight:12];
	[section2 addRow:[TGTableRow valueRowWithIdentifier:@"section2_row1" title:TGStr_BotVerification_Verify_Placeholder(content.organizationName) detail:content.emptyText copyable:NO]];
	if (content.isChecked) [screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:nil footer:nil];
	[section3 overrideUntitledHeaderHeight:0];
	[section3 overrideUntitledFooterHeight:12];
	[section3 addRow:[TGTableRow actionRowWithIdentifier:@"section3_row1" title:TGStr_BotVerification_Verify_Verify() enabled:YES action:^{ [weakSelf.bridge askForGrantTarget]; [weakSelf refreshScreen]; }]];
	[section3 addRow:[TGTableRow destructiveRowWithIdentifier:@"section3_row2" title:TGStr_BotVerification_Remove_Remove() enabled:YES action:^{ [weakSelf.bridge askForRevokeTarget]; [weakSelf refreshScreen]; }]];
	if (content.isChecked) [screen addSection:section3];
	return screen;
}

@end
