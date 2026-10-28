#import "TGDataUsageViewController.h"
#import "TGDataUsageScreen.h"
#import "TGDateUtils.h"
#import "TGSettingsService.h"
#import "TGByteFormat.h"
#import "TGNetworkUsage.h"
#import "TGFriendlyError.h"
#import "TGTableRow.h"
#import "TGStrings.h"
#import "TDError.h"

static TGTableRow *TGDataUsageValueRow(NSString *identifier, NSString *title, NSString *detail) {
	TGTableRow *row = [TGTableRow valueRowWithIdentifier:identifier title:title detail:detail copyable:NO];
	return [row styledWithTitleStyle:TGTableTextStyleBold17
		detailStyle:TGTableTextStyleSystem
		detailLines:1
		disclosed:NO];
}

@interface TGDataUsageViewController () <TGDataUsageScreenSource>

@property (nonatomic, strong) TGNetworkUsage *networkUsage;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, copy) NSString *resetResult;

@end

@implementation TGDataUsageViewController

- (instancetype)init {
	__block __weak TGDataUsageViewController *source = nil;
	self = [super initWithBuilder:^{ return TGDataUsageScreenBuild(source); } style:TGDataUsageScreenStyle()];
	if (!self)
		return nil;
	source = self;
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self loadUsage];
}

- (void)loadUsage {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService networkUsageOnlyCurrent:NO completion:^(TDNetworkStatistics *statistics, TDError *error) {
		TGNetworkUsage *usage = nil;
		if (!error && statistics)
			usage = [TGNetworkUsage usageFromStatistics:statistics];
		weakSelf.networkUsage = usage;
		weakSelf.loadFailed = usage == nil;
		[weakSelf refreshScreen];
	}];
}

- (void)retryPressed {
	self.loadFailed = NO;
	[self refreshScreen];
	[self loadUsage];
}

- (void)resetUsageWithCompletion:(void (^)(BOOL success))completion {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService resetNetworkStatisticsWithCompletion:^(TDError *error) {
		if (error) {
			weakSelf.resetResult = TGFriendlyErrorText(error.message, TGStr_Error_RequestDidNotFinish());
			completion(NO);
			return;
		}
		weakSelf.networkUsage = nil;
		weakSelf.loadFailed = NO;
		[weakSelf loadUsage];
		completion(YES);
	}];
}

- (NSString *)resetResultText {
	return self.resetResult;
}

- (BOOL)hasUsage {
	return self.networkUsage != nil;
}

- (BOOL)isUsageLoading {
	return self.networkUsage == nil && !self.loadFailed;
}

- (NSArray *)totalRows {
	TGNetworkUsage *usage = self.networkUsage;
	if (!usage)
		return @[];
	NSMutableArray *rows = [NSMutableArray array];
	[rows addObject:TGDataUsageValueRow(@"total.sent", TGStr_NetworkUsageSettings_BytesSent(),
		TGUsageFormatBytes(usage.sent))];
	[rows addObject:TGDataUsageValueRow(@"total.received", TGStr_NetworkUsageSettings_BytesReceived(),
		TGUsageFormatBytes(usage.received))];
	for (TGNetworkUsageBucket *bucket in usage.networkBuckets)
		[rows addObject:TGDataUsageValueRow([NSString stringWithFormat:@"total.network.%@", bucket.title],
			bucket.title, TGUsageFormatBytes(bucket.bytes))];
	return rows;
}

- (NSArray *)mediaRows {
	NSMutableArray *rows = [NSMutableArray array];
	for (TGNetworkUsageBucket *bucket in self.networkUsage.mediaBuckets)
		[rows addObject:TGDataUsageValueRow([NSString stringWithFormat:@"media.%@", bucket.title],
			bucket.title, TGUsageFormatBytes(bucket.bytes))];
	return rows;
}

- (NSArray *)callRows {
	TGNetworkUsage *usage = self.networkUsage;
	if (!usage)
		return @[];
	return @[
		TGDataUsageValueRow(@"calls.sent", TGStr_NetworkUsageSettings_BytesSent(),
			TGUsageFormatBytes(usage.callsSent)),
		TGDataUsageValueRow(@"calls.received", TGStr_NetworkUsageSettings_BytesReceived(),
			TGUsageFormatBytes(usage.callsReceived)),
	];
}

- (NSString *)resetFooter {
	if (!self.networkUsage || self.networkUsage.sinceDate <= 0)
		return nil;
	return TGStr_DataUsage_InfoTotalUsageSinceTime([TGDateUtils stringForFullDateAndTime:(int)self.networkUsage.sinceDate]);
}

@end
