#import "tg_decode_fault_tests.h"
#import "TDFixtures.h"
#import "TGDecodeFault.h"
#import "TDObject+Decode.h"
#import "TDFormattedText.h"
#import "TDTextEntity.h"

TGTestOutcome TGDecodeFaultTestKeepsTheLastCapacityRecordsInOrder(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	[TGDecodeFault clear];
	for (int index = 0; index < 70; index++)
		[TGDecodeFault reportTypeName:@"TDMessage" source:TGDecodeSourceUpdate reason:[NSString stringWithFormat:@"r%d", index]];
	NSArray<TGDecodeFaultRecord *> *records = [TGDecodeFault recentFaults];
	TGTestExpectEqualInteger(&outcome, records.count, 64, "the ring keeps at most 64 records");
	TGTestExpectTrue(&outcome, [records.firstObject.reason isEqualToString:@"r6"],
		"the oldest records are dropped first, so the ring starts at the seventh report");
	TGTestExpectTrue(&outcome, [records.lastObject.reason isEqualToString:@"r69"],
		"the newest record is last");
	[TGDecodeFault clear];
	TGTestExpectEqualInteger(&outcome, [TGDecodeFault recentFaults].count, 0, "clear empties the ring");
	return outcome;
}

TGTestOutcome TGDecodeFaultTestHandlerReceivesRecordsUntilRemoved(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	[TGDecodeFault clear];
	__block NSMutableArray<TGDecodeFaultRecord *> *received = [NSMutableArray array];
	[TGDecodeFault setHandler:^(TGDecodeFaultRecord *record) {
		[received addObject:record];
	}];
	[TGDecodeFault reportTypeName:@"TDUpdateChatMember" source:TGDecodeSourceUpdate reason:@"first"];
	[TGDecodeFault setHandler:nil];
	[TGDecodeFault reportTypeName:@"TDUpdateChatMember" source:TGDecodeSourceAnswer reason:@"second"];
	TGTestExpectEqualInteger(&outcome, received.count, 1, "the installed handler gets the record and nothing after it is removed");
	TGTestExpectTrue(&outcome, [received.firstObject.typeName isEqualToString:@"TDUpdateChatMember"] &&
		received.firstObject.source == TGDecodeSourceUpdate && [received.firstObject.reason isEqualToString:@"first"],
		"the handler receives the type, the source and the reason it was reported with");
	TGTestExpectEqualInteger(&outcome, [TGDecodeFault recentFaults].count, 2, "records are kept in the ring whether or not a handler is set");
	[TGDecodeFault clear];
	return outcome;
}

TGTestOutcome TGDecodeFaultTestTextDumpHasOneLinePerRecord(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	[TGDecodeFault clear];
	[TGDecodeFault reportTypeName:@"TDMessage" source:TGDecodeSourceAnswer reason:@"boom"];
	NSArray<NSString *> *lines = [[TGDecodeFault textDump] componentsSeparatedByString:@"\n"];
	TGTestExpectTrue(&outcome, [lines[0] isEqualToString:@"records 1 capacity 64"],
		"the first line names the record count and the capacity");
	TGTestExpectTrue(&outcome, lines.count == 3 && [lines[1] hasSuffix:@" answer TDMessage: boom"],
		"each record is one line: time, source, type and reason, and the dump ends with a newline");
	[TGDecodeFault clear];
	return outcome;
}

TGTestOutcome TGDecodeFaultTestDecodeOfAbsentJSONIsNilWithoutAFault(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	[TGDecodeFault clear];
	TGTestExpectTrue(&outcome, [TDTextEntity decodeJSON:nil source:TGDecodeSourceLocal] == nil,
		"an absent object decodes to nil");
	TGTestExpectTrue(&outcome, [TDTextEntity decodeJSON:[NSNull null] source:TGDecodeSourceLocal] == nil,
		"JSON null is an absent object too");
	TGTestExpectEqualInteger(&outcome, [TGDecodeFault recentFaults].count, 0, "absence is not a fault");
	[TGDecodeFault clear];
	return outcome;
}

TGTestOutcome TGDecodeFaultTestDecodeOfValidJSONIsNotAFault(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	[TGDecodeFault clear];
	TDFormattedText *text = [TDFormattedText decodeJSON:TDFixtureJSON(@"formattedText", @{ @"text" : @"hi"}) source:TGDecodeSourceUpdate];
	TGTestExpectTrue(&outcome, [text.text isEqualToString:@"hi"], "a valid object decodes to its typed model");
	TGTestExpectEqualInteger(&outcome, [TGDecodeFault recentFaults].count, 0, "a valid object is not a fault");
	[TGDecodeFault clear];
	return outcome;
}

TGTestOutcome TGDecodeFaultTestDecodeOfMalformedJSONIsReported(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	[TGDecodeFault clear];
	TDTextEntity *entity = [TDTextEntity decodeJSON:TDFixtureJSON(@"textEntity", @{ @"offset" : @"2"}) source:TGDecodeSourceUpdate];
	TGTestExpectTrue(&outcome, entity == nil, "a malformed object decodes to nil, never to a defaulted model");
	NSArray<TGDecodeFaultRecord *> *records = [TGDecodeFault recentFaults];
	TGTestExpectEqualInteger(&outcome, records.count, 1, "a malformed object is recorded once");
	TGTestExpectTrue(&outcome, [records.firstObject.typeName isEqualToString:@"TDTextEntity"] &&
		records.firstObject.source == TGDecodeSourceUpdate,
		"the record names the class and the source it was decoded from");
	TGTestExpectTrue(&outcome, [records.firstObject.reason isEqualToString:@"TDTextEntity.offset expected number, got string"],
		"the record carries the strict decoder's reason, with the field path and both JSON types");
	[TGDecodeFault clear];
	return outcome;
}
