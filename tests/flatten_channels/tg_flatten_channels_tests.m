#import "tg_flatten_channels_tests.h"
#import "../../src/TDLibClient/TGChannelsDerivation.h"
#import "../../src/Wire/Flatten/TGFlattenChannels.h"
#import "TDStatisticalGraph.h"
#import "TDStatisticalValue.h"
#import <Foundation/Foundation.h>

static NSDictionary *TGFlattenChannelsTestValue(NSString *key, NSString *title, id raw) {
	NSMutableDictionary *typed = [raw isKindOfClass:NSDictionary.class] ? [NSMutableDictionary dictionaryWithDictionary:raw] : nil;
	typed[@"@type"] = @"statisticalValue";
	return TGChannelsValue(key, title, [TDStatisticalValue objectWithJSON:typed]);
}

TGTestOutcome TGFlattenChannelsTestGraphFlattensStatisticalGraphData(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDStatisticalGraph *graph = [TDStatisticalGraph objectWithJSON:@{
		@"@type" : @"statisticalGraphData",
		@"json_data" : @"{\"columns\":[]}",
		@"zoom_token" : @"tok123",
	}];

	TGTestExpectTrue(&outcome, [TGChannelsGraphJson(graph) isEqualToString:@"{\"columns\":[]}"],
		"a statisticalGraphData's json must round-trip from json_data");
	TGTestExpectTrue(&outcome, TGChannelsGraphToken(graph) == nil,
		"a statisticalGraphData must not produce the async branch's token");
	TGTestExpectTrue(&outcome, TGChannelsGraphError(graph) == nil,
		"a statisticalGraphData must not produce the error branch's message");

	return outcome;
}

TGTestOutcome TGFlattenChannelsTestGraphFlattensStatisticalGraphAsync(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDStatisticalGraph *graph = [TDStatisticalGraph objectWithJSON:@{
		@"@type" : @"statisticalGraphAsync",
		@"token" : @"async-token-1",
	}];

	TGTestExpectTrue(&outcome, [TGChannelsGraphToken(graph) isEqualToString:@"async-token-1"],
		"a statisticalGraphAsync's token must round-trip verbatim");
	TGTestExpectTrue(&outcome, TGChannelsGraphJson(graph) == nil,
		"a statisticalGraphAsync must not produce the data branch's json");

	return outcome;
}

TGTestOutcome TGFlattenChannelsTestGraphReturnsNilForUnknownTypeOrNonDictionary(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDStatisticalGraph *unknown = [TDStatisticalGraph objectWithJSON:@{@"@type" : @"statisticalGraphSomethingElse"}];

	TGTestExpectTrue(&outcome, TGChannelsGraphJson(unknown) == nil && TGChannelsGraphToken(unknown) == nil && TGChannelsGraphError(unknown) == nil,
		"an unrecognised graph @type must read as no json, no token and no error");
	TGTestExpectTrue(&outcome, TGChannelsGraphJson(nil) == nil && TGChannelsGraphToken(nil) == nil && TGChannelsGraphError(nil) == nil,
		"a nil graph must read as no json, no token and no error, not crash");

	return outcome;
}

TGTestOutcome TGFlattenChannelsTestGraphFlattensStatisticalGraphError(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDStatisticalGraph *graph = [TDStatisticalGraph objectWithJSON:@{
		@"@type" : @"statisticalGraphError",
		@"error_message" : @"start date is too far in the past",
	}];

	TGTestExpectTrue(&outcome, [TGChannelsGraphError(graph) isEqualToString:@"start date is too far in the past"],
		"a statisticalGraphError's message must round-trip from error_message");
	TGTestExpectTrue(&outcome, TGChannelsGraphJson(graph) == nil,
		"a statisticalGraphError must not produce the data branch's json");
	TGTestExpectTrue(&outcome, TGChannelsGraphToken(graph) == nil,
		"a statisticalGraphError must not produce the async branch's token");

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
