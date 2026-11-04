#import "TDError.h"
#import "TGChannelsDerivation.h"
#import "TGMessageStatisticsViewController.h"
#import "TGDateUtils.h"
#import "TGProfileChartView.h"
#import "TGProfileStyle.h"
#import "TGClient+Channels.h"
#import "TGProfileService.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTheme.h"

@implementation TGMessageStatisticsViewController {
	NSMutableDictionary *_charts;
	UILabel *_emptyLabel;
	UIActivityIndicatorView *_spinner;
}

- (void)loadView {
	CGRect bounds = [UIScreen mainScreen].bounds;
	UIScrollView *scrollView = [[UIScrollView alloc] initWithFrame:bounds];
	scrollView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	self.view = scrollView;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	self.title = TGStr_Stats_MessageTitle();
	if ([self respondsToSelector:@selector(setEdgesForExtendedLayout:)])
		self.edgesForExtendedLayout = UIRectEdgeNone;
	self.view.backgroundColor = [[TGTheme shared] listBackgroundColour];
	_charts = [NSMutableDictionary dictionary];

	_spinner = [[UIActivityIndicatorView alloc]
		initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleGray];
	_spinner.center = CGPointMake(self.view.bounds.size.width / 2, 120);
	_spinner.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin |
		UIViewAutoresizingFlexibleRightMargin | UIViewAutoresizingFlexibleBottomMargin;
	[_spinner startAnimating];
	[self.view addSubview:_spinner];

	[self load];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

- (void)load {
	__weak typeof(self) weakSelf = self;
	[TGProfileService statisticsForMessage:self.messageId
									  inChat:self.chatId
									  isDark:NO
								  completion:^(NSArray *graphs, TDError *error) {
									  typeof(self) strongSelf = weakSelf;
									  if (!strongSelf)
										  return;
									  [strongSelf->_spinner stopAnimating];
									  [strongSelf->_spinner removeFromSuperview];
									  if (error) {
		[strongSelf showEmpty];
		return;
	}
	NSArray *list = [graphs isKindOfClass:[NSArray class]] ? graphs : @[];
									  if (!list.count) {
										  [strongSelf showEmpty];
										  return;
									  }
									  [strongSelf buildCharts:list];
								  }];
}

- (void)showEmpty {
	_emptyLabel = [[UILabel alloc] initWithFrame:CGRectInset(self.view.bounds, 24, 24)];
	_emptyLabel.text = TGStr_Stats_Graph_LoadFailed();
	_emptyLabel.textAlignment = NSTextAlignmentCenter;
	_emptyLabel.numberOfLines = 0;
	_emptyLabel.backgroundColor = [UIColor clearColor];
	_emptyLabel.textColor = [[TGTheme shared] secondaryTextColour];
	_emptyLabel.font = [UIFont systemFontOfSize:15];
	_emptyLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	[self.view addSubview:_emptyLabel];
}

- (void)buildCharts:(NSArray *)graphs {
	CGFloat width = self.view.bounds.size.width;
	CGFloat y = 12;
	for (NSDictionary *graph in graphs) {
		if (![graph isKindOfClass:[NSDictionary class]])
			continue;
		NSString *title = TGProfileText(graph[@"title"]) ?: @"";

		UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(16, y, width - 32, 20)];
		label.autoresizingMask = UIViewAutoresizingFlexibleWidth;
		label.backgroundColor = [UIColor clearColor];
		label.font = [UIFont boldSystemFontOfSize:15];
		label.textColor = [[TGTheme shared] primaryTextColour];
		label.text = title;
		[self.view addSubview:label];
		y += 24;

		TGProfileChartView *chart = [[TGProfileChartView alloc] initWithFrame:
				CGRectMake(0, y, width, 140)];
		chart.autoresizingMask = UIViewAutoresizingFlexibleWidth;
		[self.view addSubview:chart];
		if ([graph[@"key"] isKindOfClass:[NSString class]])
			_charts[graph[@"key"]] = chart;
		[self resolveGraph:graph intoChart:chart];
		y += 156;
	}
	((UIScrollView *)self.view).contentSize = CGSizeMake(width, y);
}

- (void)resolveGraph:(NSDictionary *)descriptor intoChart:(TGProfileChartView *)chart {
	TDStatisticalGraph *graph = descriptor[@"graph"];
	NSString *error = TGProfileText(TGChannelsGraphError(graph));
	if (error) {
		[self applyError:error toChart:chart];
		return;
	}
	NSString *json = TGProfileText(TGChannelsGraphJson(graph));
	if (json) {
		[self applyJson:json toChart:chart];
		return;
	}
	NSString *token = TGProfileText(TGChannelsGraphToken(graph));
	if (!token.length) {
		[self applyError:TGStr_Stats_Graph_LoadFailed() toChart:chart];
		return;
	}
	__weak typeof(self) weakSelf = self;
	[TGProfileService statisticalGraphForChat:self.chatId
										 token:token
									   zoomAtX:0
									completion:^(TDStatisticalGraph *loaded, TDError *error) {
										typeof(self) strongSelf = weakSelf;
										if (!strongSelf)
											return;
										NSString *loadedJson = TGProfileText(TGChannelsGraphJson(loaded));
										NSString *loadedError = error ? TGProfileText(error.message) : TGProfileText(TGChannelsGraphError(loaded));
										if (loadedJson) {
											[strongSelf applyJson:loadedJson toChart:chart];
											return;
										}
										[strongSelf applyError:(loadedError ?: TGStr_Stats_Graph_LoadFailed())
													  toChart:chart];
									}];
}

- (void)applyJson:(NSString *)json toChart:(TGProfileChartView *)chart {
	NSNumber *firstX = nil;
	NSNumber *lastX = nil;
	NSArray *points = TGChannelsPointsFromGraphJson(json, 30, &firstX, &lastX);
	if (!points.count) {
		[self applyError:TGStr_Stats_Graph_LoadFailed() toChart:chart];
		return;
	}
	chart.errorText = nil;
	chart.points = points;
	chart.leftDate = firstX ? [self dayTextFor:firstX] : nil;
	chart.rightDate = lastX ? [self dayTextFor:lastX] : nil;
}

- (void)applyError:(NSString *)error toChart:(TGProfileChartView *)chart {
	chart.points = @[];
	chart.errorText = TGStr_Stats_Graph_CouldNotLoad(error);
}

- (NSString *)dayTextFor:(NSNumber *)milliseconds {
	return [TGDateUtils stringForDayOfMonth:(int)([milliseconds doubleValue] / 1000.0)
								 dayOfMonth:NULL];
}

@end
