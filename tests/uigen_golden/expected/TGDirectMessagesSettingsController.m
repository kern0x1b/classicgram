#import "TGDirectMessagesSettingsController.h"
#import "TGDirectMessagesSettingsContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGDirectMessagesSettingsController ()

@property (nonatomic, strong) id<TGDirectMessagesSettingsBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGDirectMessagesSettingsController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGDirectMessagesSettingsBridge>)bridge {
	__block __weak TGDirectMessagesSettingsController *controller = nil;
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
	__weak TGDirectMessagesSettingsController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGDirectMessagesSettingsController *strongSelf = weakSelf;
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
	TGDirectMessagesSettingsContent *content = [self.bridge content];
	__weak TGDirectMessagesSettingsController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:content.screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorGrouped, TGTableAlignmentLeading, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	[section1 addRow:[TGTableRow switchRowWithIdentifier:@"section1_row1" title:TGStr_DirectMessages_Accept() on:content.isEnabled changed:^(BOOL on) { [weakSelf.bridge setEnabled:on]; [weakSelf refreshScreen]; }]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:nil footer:content.priceFooterText];
	[section2 addRow:[TGTableRow disclosureRowWithIdentifier:@"section2_row1" title:TGStr_GroupInfo_Permissions_ChargeForMessages() detail:content.priceRowDetailText action:^{ [weakSelf.screen promptWithTitle:TGStr_ChannelMessages_PriceSectionTitle() message:content.priceFooterText placeholder:nil keyboard:TGTableKeyboardNumber initial:content.starCountText button:TGStr_Conversation_LinkDialogSave() perform:^(NSString *value) { [weakSelf.bridge setStarCount:value completion:^(BOOL success) { [weakSelf.screen finishRequestWithSuccess:success successPolicy:TGTableRequestPolicyNone failurePolicy:TGTableRequestPolicyNone errorText:nil]; }]; }]; }]];
	if (content.hasTopicsChat) [section2 addRow:[TGTableRow disclosureRowWithIdentifier:@"section2_row2" title:TGStr_DirectMessages_OpenDirectMessages() detail:nil action:^{ [weakSelf.bridge openTopics]; [weakSelf refreshScreen]; }]];
	if (content.hasDetailSection) [screen addSection:section2];
	return screen;
}

@end
