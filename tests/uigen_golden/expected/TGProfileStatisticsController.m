#import "TGProfileStatisticsController.h"
#import "TGProfileStatisticsContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGTableChartData.h"
#import "TGTableRankedBarData.h"

@interface TGProfileStatisticsController ()

@property (nonatomic, strong) id<TGProfileStatisticsBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGProfileStatisticsController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGProfileStatisticsBridge>)bridge {
	__block __weak TGProfileStatisticsController *controller = nil;
	self = [super initWithBuilder:^{ return [controller buildScreen]; } style:TGTableStylePlain];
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
	__weak TGProfileStatisticsController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGProfileStatisticsController *strongSelf = weakSelf;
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
	TGProfileStatisticsContent *content = [self.bridge content];
	BOOL didFail = [self.bridge didFail];
	NSString *loadError = [self.bridge loadError];
	BOOL loading = [self.bridge loading];
	NSInteger modeIndex = [self.bridge modeIndex];
	NSArray *modeTitles = [self.bridge modeTitles];
	BOOL showEmpty = [self.bridge showEmpty];
	__weak TGProfileStatisticsController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Stats_Statistics() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 52)];
	screen.segmentedTitles = modeTitles;
	screen.segmentedSelected = modeIndex;
	screen.segmentedAction = ^(NSInteger value) { [weakSelf.bridge selectMode:value]; };
	screen.segmentedInBar = YES;
	screen.segmentedBarBackground = TGSegmentedBarBackgroundPlate;
	screen.segmentedBarInset = 10;
	screen.segmentedStyle = TGSegmentedStyleButtonGroup;
	screen.segmentedTouchDown = YES;
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	section1.loading = loading;
	section1.loadFailed = didFail;
	section1.loadingFooter = TGStr_Channel_NotificationLoading();
	section1.loadFailedFooter = loadError;
	if (loading) [screen addSection:section1];
	TGTableSection *listSection = nil;
	NSString *listTitle = nil;
	for (id<TGProfileStatisticsItem> item in content.rows) {
	    if (listSection == nil || ![item.sectionTitle isEqualToString:listTitle]) {
	        listTitle = item.sectionTitle;
	        listSection = [TGTableSection sectionWithIdentifier:listTitle header:(listTitle.length > 0 ? listTitle : nil) footer:nil];
	        [screen addSection:listSection];
	    }
	    if (item.isChart) [listSection addRow:[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"row_%@", item.identifier] height:128 data:[TGTableChartData dataWithPoints:item.points leftDate:item.leftDate rightDate:item.rightDate]]];
	    if (item.isError) [listSection addRow:[[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"row_%@", item.identifier] title:item.title detail:item.detail copyable:NO] withTitleTone:TGTableRowToneMuted]];
	    if (item.isValue) [listSection addRow:[TGTableRow valueRowWithIdentifier:[NSString stringWithFormat:@"row_%@", item.identifier] title:item.title detail:item.detail copyable:NO]];
	    if (item.isRecent) [listSection addRow:[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"row_%@", item.identifier] title:item.title subtitle:item.subtitle action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }] styledWithTitleStyle:TGTableTextStyleDefault detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:YES]];
	    if (item.isPosterTap) [listSection addRow:[[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"row_%@", item.identifier] height:49 data:[TGTableRankedBarData dataWithName:item.name subtitle:item.subtitle count:item.count fraction:item.fraction userId:item.userId]] tappedWith:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.isPosterPlain) [listSection addRow:[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"row_%@", item.identifier] height:49 data:[TGTableRankedBarData dataWithName:item.name subtitle:item.subtitle count:item.count fraction:item.fraction userId:item.userId]]];
	    if (item.isPersonTap) [listSection addRow:[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"row_%@", item.identifier] title:item.title subtitle:item.subtitle action:^{ [weakSelf.bridge selectItem:item]; [weakSelf refreshScreen]; }]];
	    if (item.isPersonPlain) [listSection addRow:[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"row_%@", item.identifier] title:item.title subtitle:item.subtitle action:nil]];
	}
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:nil footer:nil];
	section3.loading = loading;
	section3.loadFailed = didFail;
	section3.loadingFooter = TGStr_Channel_NotificationLoading();
	section3.loadFailedFooter = loadError;
	section3.emptyFooter = TGStr_Stats_Boosts_NoBoostersYet();
	if (showEmpty) [screen addSection:section3];
	return screen;
}

@end
