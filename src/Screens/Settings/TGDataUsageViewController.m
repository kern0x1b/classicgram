#import "TGDataUsageViewController.h"
#import "TGDataUsageScreen.h"
#import "TGDateUtils.h"
#import "TGSettingsService.h"
#import "TGSettingsViewControllerInternal.h"
#import "TGStorageKindName.h"
#import "TGTableRow.h"
#import "TGStrings.h"

static NSString *TGDataUsageNetworkTitle(NSString *name) {
	if ([name isEqualToString:@"wifi"])
		return TGStr_NetworkUsageSettings_Wifi();
	if ([name isEqualToString:@"mobile"])
		return TGStr_NetworkUsageSettings_Cellular();
	if ([name isEqualToString:@"roaming"])
		return TGStr_NetworkUsageSettings_Roaming();
	return TGStr_NetworkUsageSettings_Other();
}

static TGTableRow *TGDataUsageValueRow(NSString *identifier, NSString *title, NSString *detail) {
	TGTableRow *row = [TGTableRow valueRowWithIdentifier:identifier title:title detail:detail copyable:NO];
	return [row styledWithTitleStyle:TGTableTextStyleBold17
		detailStyle:TGTableTextStyleSystem
		detailLines:1
		disclosed:NO];
}

@interface TGDataUsageViewController () <TGDataUsageScreenSource, UIAlertViewDelegate>

@property (nonatomic, strong) NSArray *usageMedia;
@property (nonatomic, strong) NSDictionary *usageCalls;
@property (nonatomic, strong) NSArray *usageNetworks;
@property (nonatomic, assign) long long usageSent;
@property (nonatomic, assign) long long usageReceived;
@property (nonatomic, assign) NSInteger usageSince;

@end

@implementation TGDataUsageViewController

- (instancetype)init {
	__block __weak TGDataUsageViewController *source = nil;
	self = [super initWithBuilder:^{ return TGDataUsageScreenBuild(source); } style:TGDataUsageScreenStyle()];
	if (!self)
		return nil;
	source = self;
	_usageMedia = @[];
	_usageNetworks = @[];
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self loadUsage];
}

- (void)loadUsage {
	[self loadUsageByKind];
	[self loadUsageTotals];
}

- (void)loadUsageByKind {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService networkStatsOnlyCurrent:NO completion:^(NSArray *entries, NSInteger sinceDate) {
		NSArray *fixedKinds = @[TGStorageKindName(@"fileTypePhoto"),
			TGStorageKindName(@"fileTypeVideo"),
			TGStorageKindName(@"fileTypeAudio"),
			TGStorageKindName(@"fileTypeDocument")];
		NSMutableDictionary *media = [NSMutableDictionary dictionary];
		for (NSString *kind in fixedKinds)
			media[kind] = @0;
		long long callsSent = 0, callsReceived = 0;
		double callsDuration = 0;

		for (NSDictionary *entry in entries) {
			if (![entry isKindOfClass:[NSDictionary class]])
				continue;
			NSString *kind = [entry[@"kind"] isKindOfClass:[NSString class]]
				? entry[@"kind"]
				: @"other";
			long long sent = [entry[@"sent"] longLongValue];
			long long received = [entry[@"received"] longLongValue];
			if ([kind isEqualToString:@"calls"]) {
				callsSent += sent;
				callsReceived += received;
				callsDuration += [entry[@"duration"] doubleValue];
				continue;
			}
			NSString *title = TGStorageKindName(kind);
			NSString *bucket = title.length ? title : kind;
			long long running = [media[bucket] longLongValue];
			media[bucket] = @(running + sent + received);
		}

		NSArray *kinds = [[media allKeys] sortedArrayUsingComparator:
			^NSComparisonResult(NSString *a, NSString *b) {
				long long left = [media[a] longLongValue];
				long long right = [media[b] longLongValue];
				if (left == right)
					return [a compare:b];
				return left > right ? NSOrderedAscending : NSOrderedDescending;
			}];
		NSMutableArray *rows = [NSMutableArray array];
		for (NSString *title in kinds) {
			if ([media[title] longLongValue] <= 0 && ![fixedKinds containsObject:title])
				continue;
			[rows addObject:@{@"title" : title, @"bytes" : media[title]}];
		}

		weakSelf.usageMedia = rows;
		weakSelf.usageCalls = @{@"sent" : @(callsSent),
			@"received" : @(callsReceived),
			@"duration" : @(callsDuration)};
		weakSelf.usageSince = sinceDate;
		[weakSelf refreshScreen];
	}];
}

- (void)loadUsageTotals {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService networkTotalsOnlyCurrent:NO
									 completion:^(long long sent, long long received,
										 NSDictionary *byNetwork) {
		weakSelf.usageSent = sent;
		weakSelf.usageReceived = received;
		NSMutableArray *networks = [NSMutableArray array];
		for (NSString *name in @[ @"wifi", @"mobile", @"roaming", @"other" ]) {
			NSDictionary *values = [byNetwork isKindOfClass:[NSDictionary class]]
				? byNetwork[name]
				: nil;
			if (![values isKindOfClass:[NSDictionary class]])
				continue;
			long long total = [values[@"sent"] longLongValue] + [values[@"received"] longLongValue];
			if (total <= 0)
				continue;
			[networks addObject:@{@"name" : name,
				@"bytes" : @(total)}];
		}
		weakSelf.usageNetworks = networks;
		[weakSelf refreshScreen];
	}];
}

- (NSArray *)totalRows {
	NSMutableArray *rows = [NSMutableArray array];
	[rows addObject:TGDataUsageValueRow(@"total.sent", TGStr_NetworkUsageSettings_BytesSent(),
		TGSettingsBytes(self.usageSent))];
	[rows addObject:TGDataUsageValueRow(@"total.received", TGStr_NetworkUsageSettings_BytesReceived(),
		TGSettingsBytes(self.usageReceived))];
	for (NSDictionary *entry in self.usageNetworks) {
		NSString *name = entry[@"name"];
		[rows addObject:TGDataUsageValueRow([NSString stringWithFormat:@"total.network.%@", name],
			TGDataUsageNetworkTitle(name),
			TGSettingsBytes([entry[@"bytes"] longLongValue]))];
	}
	return rows;
}

- (BOOL)isMediaLoading {
	return !self.usageMedia.count;
}

- (NSArray *)mediaRows {
	NSMutableArray *rows = [NSMutableArray array];
	for (NSDictionary *entry in self.usageMedia) {
		NSString *title = entry[@"title"];
		[rows addObject:TGDataUsageValueRow([NSString stringWithFormat:@"media.%@", title], title,
			TGSettingsBytes([entry[@"bytes"] longLongValue]))];
	}
	return rows;
}

- (NSArray *)callRows {
	return @[
		TGDataUsageValueRow(@"calls.sent", TGStr_NetworkUsageSettings_BytesSent(),
			TGSettingsBytes([self.usageCalls[@"sent"] longLongValue])),
		TGDataUsageValueRow(@"calls.received", TGStr_NetworkUsageSettings_BytesReceived(),
			TGSettingsBytes([self.usageCalls[@"received"] longLongValue])),
	];
}

- (NSString *)resetFooter {
	if (self.usageSince <= 0)
		return nil;
	return TGStr_DataUsage_InfoTotalUsageSinceTime([TGDateUtils stringForFullDateAndTime:(int)self.usageSince]);
}

- (void)confirmResetUsage {
	UIAlertView *confirm = [[UIAlertView alloc]
			initWithTitle:TGStr_NetworkUsageSettings_ResetStats()
				  message:TGStr_NetworkUsageSettings_ResetStatsConfirmation()
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_Notifications_Reset(), nil];
	[confirm show];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (buttonIndex == alertView.cancelButtonIndex)
		return;
	[self confirmedResetUsage];
}

- (void)confirmedResetUsage {
	__weak typeof(self) weakSelf = self;
	[TGSettingsService resetNetworkStatisticsWithCompletion:^(BOOL ok) {
		if (!ok)
			return;
		weakSelf.usageMedia = @[];
		weakSelf.usageNetworks = @[];
		weakSelf.usageCalls = nil;
		weakSelf.usageSent = 0;
		weakSelf.usageReceived = 0;
		[weakSelf loadUsage];
		[weakSelf refreshScreen];
	}];
}

@end
