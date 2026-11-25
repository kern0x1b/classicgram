#import "tg_update_inbox_decode_tests.h"
#import "TDFixtures.h"
#import "TDLib.h"
#import "TDObject+Decode.h"
#import "TGUpdateDecode.h"
#import "TGClient+UpdateHandling.h"
#import "TGClient+Private.h"
#import "TGDecodeFault.h"
#import "TGUpdateRoutes.h"
#import "../update_replay/tg_update_replay_harness.h"
#import <objc/runtime.h>

static NSInteger gTGPrecodedDecodeCalls = 0;
static BOOL gTGPrecodedDecodeSawMain = NO;
static id gTGPrecodedDecodeObject = nil;
static IMP gTGPrecodedDecodeOriginal = NULL;

static id TGPrecodedCountedDecode(id self, SEL command, NSDictionary *json, TGDecodeSource source) {
	gTGPrecodedDecodeCalls++;
	if ([NSThread isMainThread])
		gTGPrecodedDecodeSawMain = YES;
	id result = ((id (*)(id, SEL, NSDictionary *, TGDecodeSource))gTGPrecodedDecodeOriginal)(self, command, json, source);
	gTGPrecodedDecodeObject = result;
	return result;
}

static NSDictionary *TGUpdateInboxValidUpdate(void) {
	return TDFixtureJSON(@"updateChatOnlineMemberCount", @{
		@"chat_id" : @1203,
		@"online_member_count" : @17,
	});
}

TGTestOutcome TGUpdateInboxDecodeForRoutingMatchesLegacyDecision(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *update = TGUpdateInboxValidUpdate();
	BOOL applicable = NO;
	TDUpdate *decoded = TGUpdateForRouting(update, &applicable);
	TDUpdate *legacy = [TDUpdate decodeJSON:update source:TGDecodeSourceUpdate];
	TGTestExpectTrue(&outcome, applicable, "a known update kind with no string @extra is prepared for routing");
	TGTestExpectTrue(&outcome, decoded != nil && legacy != nil, "the routing decode and the legacy decode both succeed");
	TGTestExpectTrue(&outcome, decoded.kind == legacy.kind, "the routing decode gives the same kind as the legacy decode");
	TGTestExpectTrue(&outcome, [[decoded jsonRepresentation] isEqualToDictionary:[legacy jsonRepresentation]],
		"the routing decode gives the same fields as the legacy decode");

	NSDictionary *response = @{
		@"@type" : @"updateChatOnlineMemberCount",
		@"@extra" : @"request-7",
		@"chat_id" : @1203,
		@"online_member_count" : @17,
	};
	applicable = YES;
	TGTestExpectTrue(&outcome, TGUpdateForRouting(response, &applicable) == nil && !applicable,
		"an object with a string @extra is left to the response path, never pre-decoded");

	NSDictionary *error = TDFixtureJSON(@"error", @{ @"code" : @400, @"message" : @"Bad Request" });
	applicable = YES;
	TGTestExpectTrue(&outcome, TGUpdateForRouting(error, &applicable) == nil && !applicable,
		"an error object is left to the error path, never pre-decoded");

	NSDictionary *unknown = @{ @"@type" : @"updateNotInTheGeneratedSchema" };
	applicable = YES;
	TGTestExpectTrue(&outcome, TGUpdateForRouting(unknown, &applicable) == nil && !applicable,
		"an unknown type is left to the old path, never pre-decoded");

	applicable = YES;
	TGTestExpectTrue(&outcome, TGUpdateForRouting(@{ @"@type" : @7 }, &applicable) == nil && !applicable,
		"a non-string @type is left to the old path, never pre-decoded");

	[TGDecodeFault clear];
	applicable = NO;
	TGTestExpectTrue(&outcome, TGUpdateForRouting(@{ @"@type" : @"updateChatOnlineMemberCount" }, &applicable) == nil && applicable,
		"a broken known update is prepared and decodes to nil, so routing drops it");
	NSUInteger faults = 0;
	for (TGDecodeFaultRecord *record in [TGDecodeFault recentFaults])
		faults += record.count;
	TGTestExpectEqualInteger(&outcome, faults, 1, "the failed pre-decode reports one decode fault");
	[TGDecodeFault clear];

	return outcome;
}

TGTestOutcome TGUpdateInboxDecodePreparesOffMainAndRoutesWithoutRedecode(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *update = TGUpdateInboxValidUpdate();
	Method method = class_getClassMethod([TDUpdate class], @selector(decodeJSON:source:));
	gTGPrecodedDecodeOriginal = method_setImplementation(method, (IMP)TGPrecodedCountedDecode);
	gTGPrecodedDecodeCalls = 0;
	gTGPrecodedDecodeSawMain = NO;
	gTGPrecodedDecodeObject = nil;

	__block TGInboxItem *item = nil;
	dispatch_queue_t queue = dispatch_queue_create("update inbox prepare", DISPATCH_QUEUE_SERIAL);
	dispatch_semaphore_t prepared = dispatch_semaphore_create(0);
	dispatch_async(queue, ^{
		@autoreleasepool {
			item = TGPrepareInboxItem(update);
		}
		dispatch_semaphore_signal(prepared);
	});
	dispatch_semaphore_wait(prepared, DISPATCH_TIME_FOREVER);

	TGTestExpectEqualInteger(&outcome, gTGPrecodedDecodeCalls, 1, "preparing an inbox item decodes the update exactly once");
	TGTestExpectTrue(&outcome, !gTGPrecodedDecodeSawMain, "the decode done while preparing an inbox item never runs on the main thread");
	TGTestExpectTrue(&outcome, item.prepared, "an update item carries the fact that its decode is already done");
	TGTestExpectTrue(&outcome, item.typed == gTGPrecodedDecodeObject,
		"the inbox item holds the very object the decoder returned, not a second decode");

	TGClient *client = TGReplayNewClient();
	__block NSInteger dispatches = 0;
	TGUpdateSetDispatchProbe(^(TGUpdateGroup group) {
		dispatches++;
	});
	[TGDecodeFault clear];

	NSInteger beforePrepared = gTGPrecodedDecodeCalls;
	[client handleUpdate:item.raw preparedUpdate:item.typed prepared:item.prepared];
	TGTestExpectEqualInteger(&outcome, gTGPrecodedDecodeCalls - beforePrepared, 0,
		"routing an already decoded item performs no second decode");
	TGTestExpectTrue(&outcome, !gTGPrecodedDecodeSawMain, "routing a prepared item keeps every decode off the main thread");
	TGTestExpectEqualInteger(&outcome, dispatches, 1, "a prepared item reaches dispatch exactly once");
	TGTestExpectEqualInteger(&outcome, [TGDecodeFault recentFaults].count, 0, "a prepared valid update reports no fault");

	NSInteger beforeLegacy = gTGPrecodedDecodeCalls;
	[client handleUpdate:item.raw];
	TGTestExpectEqualInteger(&outcome, gTGPrecodedDecodeCalls - beforeLegacy, 1,
		"a caller without a prepared item still decodes its own update once");
	TGTestExpectEqualInteger(&outcome, dispatches, 2, "the legacy caller still reaches dispatch");
	TGTestExpectTrue(&outcome, gTGPrecodedDecodeSawMain, "the counted decoder proves that decodes on the main thread are observed");

	TGUpdateSetDispatchProbe(nil);
	[TGDecodeFault clear];
	method_setImplementation(method, gTGPrecodedDecodeOriginal);

	return outcome;
}

TGTestOutcome TGUpdateInboxDecodeFaultReportingIsThreadSafe(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *broken = @{ @"@type" : @"updateChatOnlineMemberCount" };
	[TGDecodeFault clear];
	dispatch_apply(8, dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^(size_t index) {
		@autoreleasepool {
			BOOL applicable = NO;
			TGUpdateForRouting(broken, &applicable);
		}
	});

	NSUInteger faults = 0;
	for (TGDecodeFaultRecord *record in [TGDecodeFault recentFaults])
		faults += record.count;
	TGTestExpectEqualInteger(&outcome, faults, 8,
		"eight concurrent pre-decodes report eight faults without losing or racing a record");
	[TGDecodeFault clear];

	return outcome;
}
