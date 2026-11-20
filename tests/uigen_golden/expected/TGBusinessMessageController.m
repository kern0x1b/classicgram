#import "TGBusinessMessageController.h"
#import "TGBusinessMessageContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGBusinessMessageController ()

@property (nonatomic, strong) id<TGBusinessMessageBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGBusinessMessageController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGBusinessMessageBridge>)bridge {
	__block __weak TGBusinessMessageController *controller = nil;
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
	__weak TGBusinessMessageController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGBusinessMessageController *strongSelf = weakSelf;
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
	TGBusinessMessageContent *content = [self.bridge content];
	NSString *enabledFooter = [self.bridge enabledFooter];
	NSString *messageHeader = [self.bridge messageHeader];
	NSString *scheduleHeader = [self.bridge scheduleHeader];
	NSString *screenTitle = [self.bridge screenTitle];
	__weak TGBusinessMessageController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentLeading, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_Common_Save();
	rightBarItem.action = ^{ [weakSelf.bridge save]; [weakSelf refreshScreen]; };
	rightBarItem.enabled = [self canSave];
	rightBarItem.bold = YES;
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:enabledFooter];
	for (id<TGBusinessMessageItem> item in content.enabled) {
	    if (item.isSwitch) [section1 addRow:[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.identifier] title:item.title on:item.on changed:^(BOOL on) { [weakSelf.bridge toggleItem:item on:on]; }]];
	}
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:messageHeader footer:nil];
	for (id<TGBusinessMessageItem> item in content.message) {
	    if (item.isDisclosure) [section2 addRow:[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.isValue) [section2 addRow:[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] title:item.title subtitle:item.detail action:nil]];
	}
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:TGStr_BusinessMessageSetup_RecipientsSectionHeader() footer:TGStr_BusinessMessageSetup_Recipients_AwayMessageFooter()];
	for (id<TGBusinessMessageItem> item in content.recipients) {
	    if (item.isSwitch) [section3 addRow:[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"section3_%@", item.identifier] title:item.title on:item.on changed:^(BOOL on) { [weakSelf.bridge toggleItem:item on:on]; }]];
	}
	[screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"section4" header:scheduleHeader footer:nil];
	for (id<TGBusinessMessageItem> item in content.schedule) {
	    if (item.isDisclosure) [section4 addRow:[TGTableRow disclosureRowWithIdentifier:[NSString stringWithFormat:@"section4_%@", item.identifier] title:item.title detail:item.detail action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.isSwitch) [section4 addRow:[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"section4_%@", item.identifier] title:item.title on:item.on changed:^(BOOL on) { [weakSelf.bridge toggleItem:item on:on]; }]];
	}
	[screen addSection:section4];
	return screen;
}

@end
