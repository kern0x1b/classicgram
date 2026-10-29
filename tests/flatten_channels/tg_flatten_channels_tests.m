#import "tg_flatten_channels_tests.h"
#import "../../src/TDLibClient/TGChannelsDerivation.h"
#import "../../src/Wire/Flatten/TGFlattenChannels.h"
#import "TDStatisticalGraph.h"
#import "TDStatisticalValue.h"
#import <Foundation/Foundation.h>

static NSDictionary *TGFlattenChannelsTestGraph(NSString *key, NSString *title, id raw) {
	return TGChannelsGraph(key, title, [TDStatisticalGraph objectWithJSON:raw]);
}

static NSDictionary *TGFlattenChannelsTestValue(NSString *key, NSString *title, id raw) {
	NSMutableDictionary *typed = [raw isKindOfClass:NSDictionary.class] ? [NSMutableDictionary dictionaryWithDictionary:raw] : nil;
	typed[@"@type"] = @"statisticalValue";
	return TGChannelsValue(key, title, [TDStatisticalValue objectWithJSON:typed]);
}

TGTestOutcome TGFlattenChannelsTestGraphFlattensStatisticalGraphData(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *raw = @{
		@"@type" : @"statisticalGraphData",
		@"json_data" : @"{\"columns\":[]}",
		@"zoom_token" : @"tok123",
	};

	NSDictionary *flat = TGFlattenChannelsTestGraph(@"member_count_graph", @"Growth", raw);

	TGTestExpectTrue(&outcome, flat != nil,
			"a statisticalGraphData payload must flatten to a non-nil dictionary");
	TGTestExpectTrue(&outcome, [flat[@"key"] isEqualToString:@"member_count_graph"],
			"the flattened graph's key must be the caller-supplied key, not derived from the payload");
	TGTestExpectTrue(&outcome, [flat[@"title"] isEqualToString:@"Growth"],
			"the flattened graph's title must be the caller-supplied title");
	TGTestExpectTrue(&outcome, [flat[@"json"] isEqualToString:@"{\"columns\":[]}"],
			"a statisticalGraphData's json must round-trip from json_data");
	TGTestExpectTrue(&outcome, [flat[@"zoom_token"] isEqualToString:@"tok123"],
			"a statisticalGraphData's zoom_token must round-trip verbatim");
	TGTestExpectTrue(&outcome, flat[@"token"] == nil,
			"a statisticalGraphData branch must not produce the async branch's token key");

	return outcome;
}

TGTestOutcome TGFlattenChannelsTestGraphFlattensStatisticalGraphAsync(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *raw = @{
		@"@type" : @"statisticalGraphAsync",
		@"token" : @"async-token-1",
	};

	NSDictionary *flat = TGFlattenChannelsTestGraph(@"join_graph", @"Followers", raw);

	TGTestExpectTrue(&outcome, flat != nil,
			"a statisticalGraphAsync payload must flatten to a non-nil dictionary");
	TGTestExpectTrue(&outcome, [flat[@"key"] isEqualToString:@"join_graph"],
			"the async graph's key must be the caller-supplied key");
	TGTestExpectTrue(&outcome, [flat[@"title"] isEqualToString:@"Followers"],
			"the async graph's title must be the caller-supplied title");
	TGTestExpectTrue(&outcome, [flat[@"token"] isEqualToString:@"async-token-1"],
			"a statisticalGraphAsync's token must round-trip verbatim");
	TGTestExpectTrue(&outcome, flat[@"json"] == nil,
			"a statisticalGraphAsync branch must not produce the data branch's json key");

	return outcome;
}

TGTestOutcome TGFlattenChannelsTestGraphReturnsNilForUnknownTypeOrNonDictionary(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *unknown = @{@"@type" : @"statisticalGraphSomethingElse"};

	TGTestExpectTrue(&outcome, TGFlattenChannelsTestGraph(@"k", @"t", unknown) == nil,
			"an unrecognised graph @type must flatten to nil, not a partially-filled dictionary");
	TGTestExpectTrue(&outcome, TGFlattenChannelsTestGraph(@"k", @"t", nil) == nil,
			"a nil raw graph must flatten to nil, not crash");
	TGTestExpectTrue(&outcome, TGFlattenChannelsTestGraph(@"k", @"t", @"not a dictionary") == nil,
			"a non-dictionary raw graph must flatten to nil, not crash");

	return outcome;
}

TGTestOutcome TGFlattenChannelsTestGraphFlattensStatisticalGraphError(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *raw = @{
		@"@type" : @"statisticalGraphError",
		@"error_message" : @"start date is too far in the past",
	};

	NSDictionary *flat = TGFlattenChannelsTestGraph(@"join_graph", @"Followers", raw);

	TGTestExpectTrue(&outcome, flat != nil,
			"a statisticalGraphError payload must flatten to a non-nil dictionary, not be treated as absent");
	TGTestExpectTrue(&outcome, [flat[@"key"] isEqualToString:@"join_graph"],
			"the error graph's key must be the caller-supplied key");
	TGTestExpectTrue(&outcome, [flat[@"title"] isEqualToString:@"Followers"],
			"the error graph's title must be the caller-supplied title");
	TGTestExpectTrue(&outcome, [flat[@"error"] isEqualToString:@"start date is too far in the past"],
			"a statisticalGraphError's error must round-trip from error_message");
	TGTestExpectTrue(&outcome, flat[@"json"] == nil,
			"a statisticalGraphError branch must not produce the data branch's json key");
	TGTestExpectTrue(&outcome, flat[@"token"] == nil,
			"a statisticalGraphError branch must not produce the async branch's token key");

	return outcome;
}

TGTestOutcome TGFlattenChannelsTestValueFlattensRealisticPayload(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *raw = @{
		@"value" : @1500,
		@"previous_value" : @1200,
		@"growth_rate_percentage" : @25,
	};

	NSDictionary *flat = TGFlattenChannelsTestValue(@"member_count", @"Followers", raw);

	TGTestExpectTrue(&outcome, [flat[@"key"] isEqualToString:@"member_count"],
			"the flattened value's key must be the caller-supplied key");
	TGTestExpectTrue(&outcome, [flat[@"title"] isEqualToString:@"Followers"],
			"the flattened value's title must be the caller-supplied title");
	TGTestExpectEqualInteger(&outcome, [flat[@"value"] integerValue], 1500,
			"the flattened value's value must round-trip from value");
	TGTestExpectEqualInteger(&outcome, [flat[@"previous"] integerValue], 1200,
			"the flattened value's previous must round-trip from previous_value");
	TGTestExpectEqualInteger(&outcome, [flat[@"growth"] integerValue], 25,
			"the flattened value's growth must round-trip from growth_rate_percentage");

	return outcome;
}

TGTestOutcome TGFlattenChannelsTestValueReturnsNilForNonDictionaryInput(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGFlattenChannelsTestValue(@"k", @"t", nil) == nil,
			"a nil raw value must flatten to nil, not crash");
	TGTestExpectTrue(&outcome, TGFlattenChannelsTestValue(@"k", @"t", @42) == nil,
			"a non-dictionary raw value must flatten to nil, not crash");

	return outcome;
}

TGTestOutcome TGFlattenChannelsTestAddGraphsCollectsMultipleEntriesAndSkipsMissing(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSMutableArray *out = [NSMutableArray array];
	TGChannelsAddGraph(out, @"member_count_graph", @"Growth", [TDStatisticalGraph objectWithJSON:@{@"@type" : @"statisticalGraphData", @"json_data" : @"{}", @"zoom_token" : @""}]);
	TGChannelsAddGraph(out, @"join_graph", @"Followers", [TDStatisticalGraph objectWithJSON:@{@"@type" : @"statisticalGraphAsync", @"token" : @"tok"}]);
	TGChannelsAddGraph(out, @"mute_graph", @"Notifications", nil);

	TGTestExpectEqualInteger(&outcome, out.count, 2,
			"only the graphs or values that are present must produce an entry, a missing one must be skipped silently");
	TGTestExpectTrue(&outcome, [out[0][@"key"] isEqualToString:@"member_count_graph"],
			"the first collected graph must preserve the pairs order");
	TGTestExpectTrue(&outcome, [out[1][@"key"] isEqualToString:@"join_graph"],
			"the second collected graph must preserve the pairs order");

	return outcome;
}

TGTestOutcome TGFlattenChannelsTestAddGraphIgnoresNilGraph(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSMutableArray *out = [NSMutableArray array];
	TGChannelsAddGraph(out, @"k", @"t", nil);

	TGTestExpectEqualInteger(&outcome, out.count, 0,
			"a nil graph must leave the output array empty, not crash");

	return outcome;
}

TGTestOutcome TGFlattenChannelsTestAddValuesCollectsMultipleEntriesAndSkipsMissing(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSMutableArray *out = [NSMutableArray array];
	TGChannelsAddValue(out, @"member_count", @"Members", [TDStatisticalValue objectWithJSON:@{@"@type" : @"statisticalValue", @"value" : @100, @"previous_value" : @90, @"growth_rate_percentage" : @11}]);
	TGChannelsAddValue(out, @"message_count", @"Messages", [TDStatisticalValue objectWithJSON:@{@"@type" : @"statisticalValue", @"value" : @500, @"previous_value" : @400, @"growth_rate_percentage" : @25}]);
	TGChannelsAddValue(out, @"viewer_count", @"Viewing Members", nil);

	TGTestExpectEqualInteger(&outcome, out.count, 2,
			"only the graphs or values that are present must produce an entry, a missing one must be skipped silently");
	TGTestExpectTrue(&outcome, [out[0][@"key"] isEqualToString:@"member_count"],
			"the first collected value must preserve the pairs order");
	TGTestExpectTrue(&outcome, [out[1][@"key"] isEqualToString:@"message_count"],
			"the second collected value must preserve the pairs order");

	return outcome;
}

TGTestOutcome TGFlattenChannelsTestAddValueIgnoresNilValue(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSMutableArray *out = [NSMutableArray array];
	TGChannelsAddValue(out, @"k", @"t", nil);

	TGTestExpectEqualInteger(&outcome, out.count, 0,
			"a nil value must leave the output array empty, not crash");

	return outcome;
}
