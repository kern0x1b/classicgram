#import "TGProfileBoostsController.h"
#import "TGProfileBoostsContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"

@interface TGProfileBoostsController ()

@property (nonatomic, strong) id<TGProfileBoostsBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGProfileBoostsController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGProfileBoostsBridge>)bridge {
	__block __weak TGProfileBoostsController *controller = nil;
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
	__weak TGProfileBoostsController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGProfileBoostsController *strongSelf = weakSelf;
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
	TGProfileBoostsContent *content = [self.bridge content];
	BOOL canLoadMoreBoosters = [self.bridge canLoadMoreBoosters];
	BOOL hasBoosters = [self.bridge hasBoosters];
	BOOL hasFeatureRows = [self.bridge hasFeatureRows];
	BOOL hasStatus = [self.bridge hasStatus];
	NSString *summaryFooter = [self.bridge summaryFooter];
	__weak TGProfileBoostsController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Stats_Boosts() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 44)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:summaryFooter];
	for (id<TGProfileBoostsItem> item in content.summaryRows) {
	    [section1 addRow:[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section1_%@", item.identifier] title:item.title detail:item.detail copyable:NO]];
	}
	[screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:nil footer:nil];
	for (id<TGProfileBoostsItem> item in content.actionRows) {
	    [section2 addRow:[TGTableRow actionRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] title:item.title enabled:YES action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	}
	if (hasStatus) [screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:TGStr_ChannelBoost_BoostedBySectionHeader() footer:nil];
	section3.hasMore = canLoadMoreBoosters;
	section3.loadMoreAction = ^{ [weakSelf.bridge loadMoreBoosters]; };
	for (id<TGProfileBoostsItem> item in content.boosterRows) {
	    if (item.hasAction) [section3 addRow:[[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section3_%@", item.identifier] title:item.title detail:item.detail copyable:NO] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.isPlain) [section3 addRow:[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section3_%@", item.identifier] title:item.title detail:item.detail copyable:NO]];
	}
	if (hasBoosters) [screen addSection:section3];
	TGTableSection *section4 = [TGTableSection sectionWithIdentifier:@"section4" header:TGStr_ChannelBoost_LevelUnlocksSectionHeader() footer:nil];
	for (id<TGProfileBoostsItem> item in content.featureRows) {
	    [section4 addRow:[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"section4_%@", item.identifier] title:item.title detail:item.detail copyable:NO]];
	}
	if (hasFeatureRows) [screen addSection:section4];
	return screen;
}

@end
