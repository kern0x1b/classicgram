#import "TGStoryStatisticsController.h"
#import "TGStoryStatisticsContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGTableChartData.h"

@interface TGStoryStatisticsController ()

@property (nonatomic, strong) id<TGStoryStatisticsBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGStoryStatisticsController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGStoryStatisticsBridge>)bridge {
	__block __weak TGStoryStatisticsController *controller = nil;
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
	__weak TGStoryStatisticsController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGStoryStatisticsController *strongSelf = weakSelf;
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
	TGStoryStatisticsContent *content = [self.bridge content];
	BOOL didFail = [self.bridge didFail];
	NSString *loadError = [self.bridge loadError];
	BOOL loading = [self.bridge loading];
	BOOL showEmpty = [self.bridge showEmpty];
	__weak TGStoryStatisticsController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Stats_StoryTitle() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 52)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	section1.loading = loading;
	section1.loadFailed = didFail;
	section1.loadingFooter = TGStr_Channel_NotificationLoading();
	section1.loadFailedFooter = loadError;
	if (loading) [screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:nil footer:nil];
	section2.loading = !self.loaded && !self.loadFailed;
	section2.loadFailed = self.loadFailed;
	section2.emptyFooter = TGStr_Stories_NoStatisticsYet();
	if (showEmpty) [screen addSection:section2];
	TGTableSection *section3 = [TGTableSection sectionWithIdentifier:@"section3" header:nil footer:nil];
	for (id<TGStoryStatisticsItem> item in content.rows) {
	    if (item.isTitle) [section3 addRow:[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section3_%@", item.identifier] title:item.title subtitle:nil action:nil] styledWithTitleStyle:TGTableTextStyleBold15 detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO]];
	    if (item.isChart) [section3 addRow:[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"section3_%@", item.identifier] height:156 data:[TGTableChartData dataWithPoints:item.points leftDate:item.leftDate rightDate:item.rightDate inset:8]]];
	    if (item.isError) [section3 addRow:[[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section3_%@", item.identifier] title:item.title subtitle:nil action:nil] styledWithTitleStyle:TGTableTextStyleRegular16 detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO] withTitleTone:TGTableRowToneMuted]];
	}
	[screen addSection:section3];
	return screen;
}

@end
