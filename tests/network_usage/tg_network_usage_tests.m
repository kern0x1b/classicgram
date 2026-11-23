#import "tg_network_usage_tests.h"
#import "TDFixtures.h"
#import "../../src/Utilities/TGNetworkUsage.h"
#import "../../src/Utilities/TGStorageKindName.h"
#import "TDNetworkStatistics.h"
#import "TDNetworkStatisticsEntry.h"
#import "TDFileType.h"
#import "TGStrings.h"

static TDNetworkStatistics *TGNetworkUsageTestStatistics(void) {
	return [TDNetworkStatistics objectWithJSON:TDFixtureJSON(@"networkStatistics", @{
		@"since_date" : @(1700000000),
		@"entries" : @[
			TDFixtureJSON(@"networkStatisticsEntryCall", @{ @"network_type" : TDFixtureJSON(@"networkTypeWiFi", @{}),
				@"sent_bytes" : @(100), @"received_bytes" : @(200), @"duration" : @(3.5)}),
			TDFixtureJSON(@"networkStatisticsEntryFile", @{ @"file_type" : TDFixtureJSON(@"fileTypePhoto", @{}),
				@"network_type" : TDFixtureJSON(@"networkTypeMobile", @{}), @"sent_bytes" : @(1000), @"received_bytes" : @(3000)}),
			TDFixtureJSON(@"networkStatisticsEntryFile", @{ @"file_type" : TDFixtureJSON(@"fileTypeVideo", @{}),
				@"network_type" : TDFixtureJSON(@"networkTypeWiFi", @{}), @"sent_bytes" : @(5000), @"received_bytes" : @(0)}),
			TDFixtureJSON(@"networkStatisticsEntryFile", @{ @"file_type" : TDFixtureJSON(@"fileTypeSticker", @{}),
				@"network_type" : TDFixtureJSON(@"networkTypeNone", @{}), @"sent_bytes" : @(0), @"received_bytes" : @(7)}),
			TDFixtureJSON(@"networkStatisticsEntryFile", @{ @"file_type" : TDFixtureJSON(@"fileTypeAnimation", @{}),
				@"network_type" : TDFixtureJSON(@"networkTypeMobileRoaming", @{}), @"sent_bytes" : @(0), @"received_bytes" : @(0)}),
		],
	})];
}

static TGNetworkUsageBucket *TGNetworkUsageTestBucket(NSArray<TGNetworkUsageBucket *> *buckets, NSString *title) {
	for (TGNetworkUsageBucket *bucket in buckets) {
		if ([bucket.title isEqualToString:title])
			return bucket;
	}
	return nil;
}

TGTestOutcome TGNetworkUsageTestDecodesEveryEntryKind(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDNetworkStatistics *statistics = TGNetworkUsageTestStatistics();
	TGTestExpectTrue(&outcome, statistics != nil, "a networkStatistics object must decode");
	TGTestExpectEqualInteger(&outcome, statistics.sinceDate, 1700000000,
			"the since date must decode as an int32");
	TGTestExpectEqualInteger(&outcome, statistics.entries.count, 5,
			"every entry in the array must decode, call and file alike");
	TGTestExpectTrue(&outcome,
			statistics.entries[0].kind == TDNetworkStatisticsEntryKindNetworkStatisticsEntryCall,
			"a networkStatisticsEntryCall must decode as the call kind");
	TGTestExpectTrue(&outcome,
			statistics.entries[1].kind == TDNetworkStatisticsEntryKindNetworkStatisticsEntryFile,
			"a networkStatisticsEntryFile must decode as the file kind");

	return outcome;
}

TGTestOutcome TGNetworkUsageTestRefusesAnotherStatisticsType(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDNetworkStatistics *statistics = [TDNetworkStatistics objectWithJSON:@{
		@"@type" : @"storageStatistics",
		@"since_date" : @(1700000000),
		@"entries" : @[],
	}];
	TGTestExpectTrue(&outcome, statistics == nil,
			"a JSON object of another @type must not decode as network statistics");

	return outcome;
}

TGTestOutcome TGNetworkUsageTestTotalsCountCallsAndFilesOnEveryNetwork(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGNetworkUsage *usage = [TGNetworkUsage usageFromStatistics:TGNetworkUsageTestStatistics()];
	TGTestExpectTrue(&outcome, usage != nil, "well-formed statistics must derive a usage");
	TGTestExpectEqualLongLong(&outcome, usage.sent, 6100,
			"sent must add every entry, calls and files, including the none network");
	TGTestExpectEqualLongLong(&outcome, usage.received, 3207,
			"received must add every entry, calls and files, including the none network");
	TGTestExpectEqualLongLong(&outcome, usage.callsSent, 100, "calls sent must add only the call entries");
	TGTestExpectEqualLongLong(&outcome, usage.callsReceived, 200,
			"calls received must add only the call entries");
	TGTestExpectEqualInteger(&outcome, usage.sinceDate, 1700000000,
			"the since date must come from the statistics");

	return outcome;
}

TGTestOutcome TGNetworkUsageTestMediaKeepsTheFourFixedTypesAndSortsLargestFirst(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGNetworkUsage *usage = [TGNetworkUsage usageFromStatistics:TGNetworkUsageTestStatistics()];
	TGTestExpectEqualInteger(&outcome, usage.mediaBuckets.count, 5,
			"the four fixed types and every non-empty other type must be the media rows");
	TGTestExpectTrue(&outcome,
			[usage.mediaBuckets[0].title isEqualToString:TGStorageFileTypeTitle(TDFileTypeKindFileTypeVideo)],
			"the largest media row must come first");
	TGTestExpectEqualLongLong(&outcome, usage.mediaBuckets[0].bytes, 5000,
			"the largest media row must hold the video bytes");

	TGNetworkUsageBucket *photos = TGNetworkUsageTestBucket(usage.mediaBuckets,
			TGStorageFileTypeTitle(TDFileTypeKindFileTypePhoto));
	TGTestExpectTrue(&outcome, photos != nil, "the photo row must be present");
	TGTestExpectEqualLongLong(&outcome, photos.bytes, 4000, "the photo row must hold sent and received bytes");

	TGNetworkUsageBucket *stickers = TGNetworkUsageTestBucket(usage.mediaBuckets,
			TGStorageFileTypeTitle(TDFileTypeKindFileTypeSticker));
	TGTestExpectTrue(&outcome, stickers != nil, "a non-empty other file type must get its own row");
	TGTestExpectEqualLongLong(&outcome, stickers.bytes, 7,
			"a sticker row must hold the bytes received on the none network");

	TGNetworkUsageBucket *music = TGNetworkUsageTestBucket(usage.mediaBuckets,
			TGStorageFileTypeTitle(TDFileTypeKindFileTypeAudio));
	TGTestExpectTrue(&outcome, music != nil, "the audio row must stay even at zero bytes");
	TGTestExpectEqualLongLong(&outcome, music.bytes, 0, "the audio row must be zero when no audio moved");

	TGNetworkUsageBucket *animations = TGNetworkUsageTestBucket(usage.mediaBuckets,
			TGStorageFileTypeTitle(TDFileTypeKindFileTypeAnimation));
	TGTestExpectTrue(&outcome, animations == nil,
			"an empty non-fixed file type must not get a row");

	return outcome;
}

TGTestOutcome TGNetworkUsageTestNetworksKeepOnlyNonEmptyRowsAndSkipNone(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGNetworkUsage *usage = [TGNetworkUsage usageFromStatistics:TGNetworkUsageTestStatistics()];
	TGTestExpectEqualInteger(&outcome, usage.networkBuckets.count, 2,
			"only the wifi and cellular networks have bytes, so only they get rows");
	TGTestExpectTrue(&outcome,
			[usage.networkBuckets[0].title isEqualToString:TGStr_NetworkUsageSettings_Wifi()],
			"the wifi row must come first in the fixed network order");
	TGTestExpectEqualLongLong(&outcome, usage.networkBuckets[0].bytes, 5300,
			"the wifi row must add the call bytes and the video bytes");
	TGTestExpectTrue(&outcome,
			[usage.networkBuckets[1].title isEqualToString:TGStr_NetworkUsageSettings_Cellular()],
			"the cellular row must follow wifi");
	TGTestExpectEqualLongLong(&outcome, usage.networkBuckets[1].bytes, 4000,
			"the cellular row must hold the photo bytes");
	TGTestExpectTrue(&outcome,
			TGNetworkUsageTestBucket(usage.networkBuckets, TGStr_NetworkUsageSettings_Other()) == nil,
			"the none network's 7 bytes must not appear as an other row");

	return outcome;
}

TGTestOutcome TGNetworkUsageTestEmptyStatisticsKeepTheFixedMediaRowsAtZero(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDNetworkStatistics *statistics = [TDNetworkStatistics objectWithJSON:TDFixtureJSON(@"networkStatistics", @{
		@"since_date" : @(0),
		@"entries" : @[],
	})];
	TGNetworkUsage *usage = [TGNetworkUsage usageFromStatistics:statistics];
	TGTestExpectTrue(&outcome, usage != nil, "statistics with no entries must still derive a usage");
	TGTestExpectEqualLongLong(&outcome, usage.sent, 0, "no entries must mean no sent bytes");
	TGTestExpectEqualLongLong(&outcome, usage.received, 0, "no entries must mean no received bytes");
	TGTestExpectEqualInteger(&outcome, usage.mediaBuckets.count, 4,
			"the four fixed media rows must be present at zero");
	TGTestExpectEqualInteger(&outcome, usage.networkBuckets.count, 0,
			"no entries must mean no network rows");

	return outcome;
}
