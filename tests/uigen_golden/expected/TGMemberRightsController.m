#import "TGMemberRightsController.h"
#import "TGMemberRightsContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGMemberRightsController ()

@property (nonatomic, strong) id<TGMemberRightsBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGMemberRightsController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGMemberRightsBridge>)bridge {
	__block __weak TGMemberRightsController *controller = nil;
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
	__weak TGMemberRightsController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGMemberRightsController *strongSelf = weakSelf;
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
	TGMemberRightsContent *content = [self.bridge content];
	NSString *customTitle = [self.bridge customTitle];
	NSString *durationFooter = [self.bridge durationFooter];
	NSString *durationText = [self.bridge durationText];
	BOOL isEditable = [self.bridge isEditable];
	BOOL isLoading = [self.bridge isLoading];
	BOOL isReadOnly = [self.bridge isReadOnly];
	BOOL isSaveEnabled = [self.bridge isSaveEnabled];
	NSString *rankFooter = [self.bridge rankFooter];
	NSString *rightsFooter = [self.bridge rightsFooter];
	NSString *rightsHeader = [self.bridge rightsHeader];
	NSString *screenTitle = [self.bridge screenTitle];
	BOOL showsDone = [self.bridge showsDone];
	BOOL showsDurationSection = [self.bridge showsDurationSection];
	BOOL showsFailure = [self.bridge showsFailure];
	BOOL showsRankSection = [self.bridge showsRankSection];
	BOOL showsTransferSection = [self.bridge showsTransferSection];
	NSString *transferFooter = [self.bridge transferFooter];
	__weak TGMemberRightsController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:screenTitle copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableBarItem *rightBarItem = [TGTableBarItem barItem];
	rightBarItem.title = TGStr_Common_Done();
	rightBarItem.action = ^{ [weakSelf.bridge save]; [weakSelf refreshScreen]; };
	rightBarItem.enabled = isSaveEnabled;
	rightBarItem.bold = YES;
	rightBarItem.hidden = !(showsDone);
	screen.rightBarItems = @[ rightBarItem ];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"rank" header:TGStr_Group_EditAdmin_RankTitle() footer:rankFooter];
	[section1 addRow:[[[[[TGTableRow textRowWithIdentifier:@"rank" title:nil text:customTitle placeholder:TGStr_Stickers_SuggestNone() numeric:NO secure:NO changed:^(NSString *text) { [weakSelf.bridge setCustomTitle:text]; }] limitedToLength:16] disabledWhen:isReadOnly] withoutCorrection] fillingRow]];
	if (showsRankSection) [screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"rights" header:rightsHeader footer:rightsFooter];
	section2.loading = isLoading;
	section2.loadFailed = showsFailure;
	section2.loadingFooter = TGStr_Channel_NotificationLoading();
	section2.loadFailedFooter = TGStr_Login_UnknownError();
	for (id<TGMemberRightsItem> item in content.rights) {
	    [section2 addRow:[[TGTableRow switchRowWithIdentifier:[NSString stringWithFormat:@"rights_%@", item.key] title:item.title on:item.on changed:^(BOOL on) { [weakSelf.bridge toggleItem:item on:on]; }] enabledWhen:isEditable]];
	}
	[screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"duration" header:TGStr_GroupPermission_Duration() footer:durationFooter];
	[section3 addRow:[TGTableRow disclosureRowWithIdentifier:@"duration" title:TGStr_GroupPermission_Duration() detail:durationText action:^{ [weakSelf.bridge chooseDuration]; [weakSelf refreshScreen]; }]];
	if (showsDurationSection) [screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"transfer" header:nil footer:transferFooter];
	[section4 addRow:[TGTableRow destructiveRowWithIdentifier:@"transfer" title:TGStr_Group_EditAdmin_TransferOwnership() enabled:YES action:^{ [weakSelf.bridge transferOwnership]; [weakSelf refreshScreen]; }]];
	if (showsTransferSection) [screen addSection:section4];
	return screen;
}

@end
