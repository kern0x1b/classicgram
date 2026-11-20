#import "TGPrepaidGiveawayEditorController.h"
#import "TGPrepaidGiveawayEditorContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGPrepaidGiveawayEditorController ()

@property (nonatomic, strong) id<TGPrepaidGiveawayEditorBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGPrepaidGiveawayEditorController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGPrepaidGiveawayEditorBridge>)bridge {
	__block __weak TGPrepaidGiveawayEditorController *controller = nil;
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
	__weak TGPrepaidGiveawayEditorController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGPrepaidGiveawayEditorController *strongSelf = weakSelf;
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
	TGPrepaidGiveawayEditorContent *content = [self.bridge content];
	NSString *dateText = [self.bridge dateText];
	BOOL onlyNewMembers = [self.bridge onlyNewMembers];
	NSString *prizeDetail = [self.bridge prizeDetail];
	NSString *prizeTitle = [self.bridge prizeTitle];
	BOOL publicWinners = [self.bridge publicWinners];
	__weak TGPrepaidGiveawayEditorController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_BoostGift_StartGiveaway() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentLeading, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_BoostGift_StartConfirmation_Start();
	rightBarItem.action = ^{ [weakSelf.bridge launchTapped]; [weakSelf refreshScreen]; };
	rightBarItem.bold = YES;
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:TGStr_Stars_Transaction_Giveaway_Prize() footer:nil];
	[section1 addRow:[TGTableRow valueRowWithIdentifier:@"section1_row1" title:prizeTitle detail:prizeDetail copyable:NO]];
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:TGStr_Chat_Giveaway_Message_DateTitle() footer:nil];
	[section2 addRow:[TGTableRow disclosureRowWithIdentifier:@"section2_row1" title:TGStr_Stars_Transaction_Date() detail:dateText action:^{ [weakSelf.bridge openDatePicker]; [weakSelf refreshScreen]; }]];
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:nil footer:TGStr_BoostGift_Group_LimitMembersInfo()];
	[section3 addRow:[TGTableRow switchRowWithIdentifier:@"section3_row1" title:TGStr_BoostGift_Group_OnlyNewMembers() on:onlyNewMembers changed:^(BOOL on) { [weakSelf.bridge setOnlyNewMembers:on]; }]];
	[screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"section4" header:nil footer:TGStr_BoostGift_WinnersInfo()];
	[section4 addRow:[TGTableRow switchRowWithIdentifier:@"section4_row1" title:TGStr_BoostGift_Winners() on:publicWinners changed:^(BOOL on) { [weakSelf.bridge setPublicWinners:on]; }]];
	[screen addSection:section4];
	return screen;
}

@end
