#import "TGBusinessConnectedBotController.h"
#import "TGBusinessConnectedBotContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGBusinessConnectedBotController ()

@property (nonatomic, strong) id<TGBusinessConnectedBotBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGBusinessConnectedBotController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGBusinessConnectedBotBridge>)bridge {
	__block __weak TGBusinessConnectedBotController *controller = nil;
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
	__weak TGBusinessConnectedBotController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGBusinessConnectedBotController *strongSelf = weakSelf;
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
	TGBusinessConnectedBotContent *content = [self.bridge content];
	NSString *botDetail = [self.bridge botDetail];
	BOOL hasBot = [self.bridge hasBot];
	__weak TGBusinessConnectedBotController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_ChatbotSetup_TitleItem() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_Common_Save();
	rightBarItem.action = ^{ [weakSelf.bridge save]; [weakSelf refreshScreen]; };
	rightBarItem.enabled = [self canSave];
	rightBarItem.bold = YES;
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:TGStr_ChatbotSetup_Text()];
	[section1 addRow:[TGTableRow disclosureRowWithIdentifier:@"section1_row1" title:TGStr_Business_Bot() detail:botDetail action:^{ [weakSelf.bridge askForBotUsername]; [weakSelf refreshScreen]; }]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:TGStr_BusinessMessageSetup_RecipientsSectionHeader() footer:nil];
	for (id<TGBusinessConnectedBotItem> item in content.recipients) {
	    [section2 addRow:[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] title:item.title on:item.selected changed:^(BOOL on) { [weakSelf.bridge toggleItem:item on:on]; }]];
	}
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:TGStr_ChatbotSetup_PermissionsSectionHeader() footer:nil];
	for (id<TGBusinessConnectedBotItem> item in content.rights) {
	    [section3 addRow:[[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"section3_%@", item.identifier] title:item.title on:item.selected changed:^(BOOL on) { [weakSelf.bridge toggleItem:item on:on]; }] wrappingTitleToLines:0]];
	}
	[screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"section4" header:nil footer:nil];
	[section4 addRow:[TGTableRow destructiveRowWithIdentifier:@"section4_row1" title:TGStr_Business_DisconnectBot() enabled:YES action:^{ [weakSelf.bridge confirmDisconnect]; [weakSelf refreshScreen]; }]];
	if (hasBot) [screen addSection:section4];
	return screen;
}

@end
