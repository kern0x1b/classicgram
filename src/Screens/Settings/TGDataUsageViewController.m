#import "TGDataUsageViewController.h"
#import "TGDataUsageListBridge.h"
#import "TGDataUsageModels.h"
#import "TGNetworkUsage.h"
#import "TGSettingsService.h"
#import "TGDateUtils.h"
#import "TGFriendlyError.h"
#import "TGStrings.h"
#import "TDError.h"

@interface TGDataUsageViewController () <TGDataUsageListHandler>

@property (nonatomic, strong) TGDataUsageListBridge *list;
@property (nonatomic, strong) TGNetworkUsage *networkUsage;
@property (nonatomic, assign) BOOL loadFailed;
@property (nonatomic, copy) NSString *resetResult;

- (void)loadUsage;
- (void)reloadScreen;
- (NSDictionary *)modelsByList;

@end

@implementation TGDataUsageViewController

- (instancetype)init {
	TGDataUsageListBridge *list = [[TGDataUsageListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self loadUsage];
}

- (void)reloadScreen {
	__weak typeof(self) weakSelf = self;
	[self.list loadWithCompletion:^(NSError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (strongSelf)
			[strongSelf refreshScreen];
	}];
}

- (void)loadUsage {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService networkUsageOnlyCurrent:NO completion:^(TDNetworkStatistics *statistics, TDError *error) {
		TGNetworkUsage *usage = nil;
		if (!error && statistics)
			usage = [TGNetworkUsage usageFromStatistics:statistics];
		weakSelf.networkUsage = usage;
		weakSelf.loadFailed = usage == nil;
		[weakSelf reloadScreen];
	}];
}

- (void)retryPressed {
	self.loadFailed = NO;
	[self reloadScreen];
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

- (NSDictionary *)modelsByList {
	TGNetworkUsage *usage = self.networkUsage;
	NSMutableArray *total = [NSMutableArray array];
	NSMutableArray *media = [NSMutableArray array];
	NSMutableArray *calls = [NSMutableArray array];
	if (usage) {
		[total addObject:[[TGNetworkUsageBucket alloc] initWithTitle:TGStr_NetworkUsageSettings_BytesSent() bytes:usage.sent]];
		[total addObject:[[TGNetworkUsageBucket alloc] initWithTitle:TGStr_NetworkUsageSettings_BytesReceived() bytes:usage.received]];
		[total addObjectsFromArray:usage.networkBuckets];
		[media addObjectsFromArray:usage.mediaBuckets];
		[calls addObject:[[TGNetworkUsageBucket alloc] initWithTitle:TGStr_NetworkUsageSettings_BytesSent() bytes:usage.callsSent]];
		[calls addObject:[[TGNetworkUsageBucket alloc] initWithTitle:TGStr_NetworkUsageSettings_BytesReceived() bytes:usage.callsReceived]];
	}
	return @{ @"totalRows": total, @"mediaRows": media, @"callRows": calls };
}

- (void)loadModelsWithCompletion:(void (^)(TGDataUsageModels *container, NSError *error))completion {
	TGDataUsageModels *container = [[TGDataUsageModels alloc] init];
	NSDictionary *models = [self modelsByList];
	container.totalRows = models[@"totalRows"];
	container.mediaRows = models[@"mediaRows"];
	container.callRows = models[@"callRows"];
	completion(container, nil);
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

- (NSString *)resetFooter {
	if (!self.networkUsage || self.networkUsage.sinceDate <= 0)
		return nil;
	return TGStr_DataUsage_InfoTotalUsageSinceTime([TGDateUtils stringForFullDateAndTime:(int)self.networkUsage.sinceDate]);
}

@end
