#import "TGMessageStatisticsController.h"
#import "TGMessageStatisticsContent.h"
#import "TGStrings.h"
#import "TGTableEnvironment.h"
#import "TGTableKit.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"
#import "TGTableBarItem.h"
#import "TGTableChartData.h"

@interface TGMessageStatisticsController ()

@property (nonatomic, strong) id<TGMessageStatisticsBridge> ownedBridge;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, assign) BOOL saving;

- (TGTableScreen *)buildScreen;
- (BOOL)canSave;
- (void)loadContent;

@end

@implementation TGMessageStatisticsController

- (instancetype)init {
	return [self initWithBridge:nil];
}

- (instancetype)initWithBridge:(id<TGMessageStatisticsBridge>)bridge {
	__block __weak TGMessageStatisticsController *controller = nil;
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
	__weak TGMessageStatisticsController *weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong TGMessageStatisticsController *strongSelf = weakSelf;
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
	TGMessageStatisticsContent *content = [self.bridge content];
	BOOL didFail = [self.bridge didFail];
	NSString *loadError = [self.bridge loadError];
	BOOL loading = [self.bridge loading];
	__weak TGMessageStatisticsController *weakSelf = self;
	TGTableScreen *screen = [TGTableScreen screenWithTitle:TGStr_Stats_MessageTitle() copiedText:nil fidelity:TGTableFidelityMake(TGTableSeparatorSystem, TGTableAlignmentSystem, TGTableLinkHighlightSystem, TGTableAppearKeep, 8, 1, 52)];
	TGTableSection *section1 = [TGTableSection sectionWithIdentifier:@"section1" header:nil footer:nil];
	section1.loading = loading;
	section1.loadFailed = didFail;
	section1.loadingFooter = TGStr_Channel_NotificationLoading();
	section1.loadFailedFooter = loadError;
	if (loading) [screen addSection:section1];
	TGTableSection *section2 = [TGTableSection sectionWithIdentifier:@"section2" header:nil footer:nil];
	for (id<TGMessageStatisticsItem> item in content.rows) {
	    if (item.isTitle) [section2 addRow:[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] title:item.title subtitle:nil action:nil] styledWithTitleStyle:TGTableTextStyleBold15 detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO]];
	    if (item.isChart) [section2 addRow:[TGTableRow componentRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] height:156 data:[TGTableChartData dataWithPoints:item.points leftDate:item.leftDate rightDate:item.rightDate]]];
	    if (item.isError) [section2 addRow:[[[TGTableRow subtitleRowWithIdentifier:[NSString stringWithFormat:@"section2_%@", item.identifier] title:item.title subtitle:nil action:nil] styledWithTitleStyle:TGTableTextStyleRegular16 detailStyle:TGTableTextStyleDefault detailLines:1 disclosed:NO] withTitleTone:TGTableRowToneMuted]];
	}
	[screen addSection:section2];
	return screen;
}

@end
