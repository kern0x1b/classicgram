#import "TGNetworkUsage.h"
#import "TDNetworkStatistics.h"
#import "TDNetworkStatisticsEntry.h"
#import "TDNetworkStatisticsEntryCall.h"
#import "TDNetworkStatisticsEntryFile.h"
#import "TDNetworkType.h"
#import "TDFileType.h"
#import "TGStorageKindName.h"
#import "TGStrings.h"

@implementation TGNetworkUsageBucket

- (instancetype)initWithTitle:(NSString *)title bytes:(long long)bytes {
	self = [super init];
	if (!self)
		return nil;
	_title = [title copy];
	_bytes = bytes;
	return self;
}

@end

@interface TGNetworkUsage ()

@property (nonatomic, assign, readwrite) long long sent;
@property (nonatomic, assign, readwrite) long long received;
@property (nonatomic, assign, readwrite) long long callsSent;
@property (nonatomic, assign, readwrite) long long callsReceived;
@property (nonatomic, assign, readwrite) int32_t sinceDate;
@property (nonatomic, copy, readwrite) NSArray<TGNetworkUsageBucket *> *mediaBuckets;
@property (nonatomic, copy, readwrite) NSArray<TGNetworkUsageBucket *> *networkBuckets;

@end

static NSArray<NSString *> *TGNetworkUsageFixedMediaTitles(void) {
	return @[
		TGStorageFileTypeTitle(TDFileTypeKindFileTypePhoto),
		TGStorageFileTypeTitle(TDFileTypeKindFileTypeVideo),
		TGStorageFileTypeTitle(TDFileTypeKindFileTypeAudio),
		TGStorageFileTypeTitle(TDFileTypeKindFileTypeDocument),
	];
}

static NSArray<NSString *> *TGNetworkUsageNetworkTitles(void) {
	return @[
		TGStr_NetworkUsageSettings_Wifi(),
		TGStr_NetworkUsageSettings_Cellular(),
		TGStr_NetworkUsageSettings_Roaming(),
		TGStr_NetworkUsageSettings_Other(),
	];
}

static NSString *TGNetworkUsageNetworkTitle(TDNetworkTypeKind kind) {
	switch (kind) {
		case TDNetworkTypeKindNetworkTypeWiFi: return TGStr_NetworkUsageSettings_Wifi();
		case TDNetworkTypeKindNetworkTypeMobile: return TGStr_NetworkUsageSettings_Cellular();
		case TDNetworkTypeKindNetworkTypeMobileRoaming: return TGStr_NetworkUsageSettings_Roaming();
		case TDNetworkTypeKindNetworkTypeNone:
		case TDNetworkTypeKindNetworkTypeOther:
		case TDNetworkTypeKindUnknown:
			return TGStr_NetworkUsageSettings_Other();
	}
	return TGStr_NetworkUsageSettings_Other();
}

@implementation TGNetworkUsage

+ (nullable instancetype)usageFromStatistics:(TDNetworkStatistics *)statistics {
	long long sent = 0;
	long long received = 0;
	long long callsSent = 0;
	long long callsReceived = 0;
	NSMutableDictionary<NSString *, NSNumber *> *media = [NSMutableDictionary dictionary];
	NSMutableDictionary<NSString *, NSNumber *> *networks = [NSMutableDictionary dictionary];
	for (NSString *title in TGNetworkUsageFixedMediaTitles())
		media[title] = @0;

	for (TDNetworkStatisticsEntry *entry in statistics.entries) {
		TDNetworkType *network = nil;
		long long entrySent = 0;
		long long entryReceived = 0;
		switch (entry.kind) {
			case TDNetworkStatisticsEntryKindNetworkStatisticsEntryCall: {
				TDNetworkStatisticsEntryCall *call = (TDNetworkStatisticsEntryCall *)entry;
				network = call.networkType;
				entrySent = call.sentBytes;
				entryReceived = call.receivedBytes;
				callsSent += entrySent;
				callsReceived += entryReceived;
				break;
			}
			case TDNetworkStatisticsEntryKindNetworkStatisticsEntryFile: {
				TDNetworkStatisticsEntryFile *file = (TDNetworkStatisticsEntryFile *)entry;
				network = file.networkType;
				entrySent = file.sentBytes;
				entryReceived = file.receivedBytes;
				NSString *title = TGStorageFileTypeTitle(file.fileType.kind);
				media[title] = @([media[title] longLongValue] + entrySent + entryReceived);
				break;
			}
			case TDNetworkStatisticsEntryKindUnknown:
				return nil;
		}
		sent += entrySent;
		received += entryReceived;
		if (network.kind == TDNetworkTypeKindNetworkTypeNone)
			continue;
		NSString *networkTitle = TGNetworkUsageNetworkTitle(network.kind);
		networks[networkTitle] = @([networks[networkTitle] longLongValue] + entrySent + entryReceived);
	}

	NSArray<NSString *> *fixedMediaTitles = TGNetworkUsageFixedMediaTitles();
	NSArray<NSString *> *sortedMediaTitles = [[media allKeys] sortedArrayUsingComparator:
		^NSComparisonResult(NSString *a, NSString *b) {
			long long left = [media[a] longLongValue];
			long long right = [media[b] longLongValue];
			if (left == right)
				return [a compare:b];
			return left > right ? NSOrderedAscending : NSOrderedDescending;
		}];
	NSMutableArray<TGNetworkUsageBucket *> *mediaBuckets = [NSMutableArray array];
	for (NSString *title in sortedMediaTitles) {
		long long bytes = [media[title] longLongValue];
		if (bytes <= 0 && ![fixedMediaTitles containsObject:title])
			continue;
		[mediaBuckets addObject:[[TGNetworkUsageBucket alloc] initWithTitle:title bytes:bytes]];
	}

	NSMutableArray<TGNetworkUsageBucket *> *networkBuckets = [NSMutableArray array];
	for (NSString *title in TGNetworkUsageNetworkTitles()) {
		long long bytes = [networks[title] longLongValue];
		if (bytes <= 0)
			continue;
		[networkBuckets addObject:[[TGNetworkUsageBucket alloc] initWithTitle:title bytes:bytes]];
	}

	TGNetworkUsage *usage = [[TGNetworkUsage alloc] init];
	usage.sent = sent;
	usage.received = received;
	usage.callsSent = callsSent;
	usage.callsReceived = callsReceived;
	usage.sinceDate = statistics.sinceDate;
	usage.mediaBuckets = mediaBuckets;
	usage.networkBuckets = networkBuckets;
	return usage;
}

@end
