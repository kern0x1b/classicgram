#import "tg_typed_answer_tests.h"
#import "TDFixtures.h"
#import "../support/tg_client_test_double.h"
#import "TDAnswer.h"
#import "TDError.h"
#import "TDFormattedText.h"
#import "TDGetMessage.h"
#import "TDMessage.h"
#import "TDMessageContent.h"
#import "TDObject.h"
#import "TDStrictDecode.h"
#import "TGClient+TypedAnswer.h"
#import "TGDecodeFault.h"

static BOOL TGTypedAnswerWait(BOOL (^condition)(void)) {
	NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:5.0];
	while (!condition() && [deadline timeIntervalSinceNow] > 0)
		[[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.005]];
	return condition();
}

static NSInteger gTypedAnswerProbeCalls = 0;
static BOOL gTypedAnswerProbeOnMain = YES;

@interface TGTypedAnswerProbe : TDObject
@end

@implementation TGTypedAnswerProbe

+ (instancetype)objectWithJSON:(id)json error:(TDError **)error {
	gTypedAnswerProbeCalls++;
	gTypedAnswerProbeOnMain = [NSThread isMainThread];
	return [super objectWithJSON:json error:error];
}

@end

static NSDictionary *TGTypedAnswerFormatted(NSString *text) {
	return TDFixtureJSON(@"formattedText", @{ @"text" : text, @"entities" : @[]});
}

TGTestOutcome TGTypedAnswerTestDecodesTheRequestsResultClass(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDError *error = nil;
	id formatted = TDDecodeAnswer(TGTypedAnswerFormatted(@"hi"), [TDFormattedText class], &error);
	TGTestExpectTrue(&outcome, [formatted isKindOfClass:TDFormattedText.class],
			"a formattedText answer decodes to the request's result class");
	TGTestExpectTrue(&outcome, [[formatted text] isEqualToString:@"hi"],
			"the decoded result carries the answer's fields");
	TGTestExpectTrue(&outcome, error == nil, "a decoded result comes with no error");

	NSDictionary *expired = TDFixtureJSON(@"messageExpiredPhoto", @{});
	id content = TDDecodeAnswer(expired, [TDMessageContent class], &error);
	TGTestExpectTrue(&outcome, [content isKindOfClass:TDMessageContent.class] && ![content isUnknown],
			"an abstract result class accepts a known variant of it");
	TGTestExpectTrue(&outcome, error == nil, "a known variant comes with no error");

	return outcome;
}

TGTestOutcome TGTypedAnswerTestErrorAnswerIsATDErrorWithNoResult(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDError *error = nil;
	id result = TDDecodeAnswer(TDFixtureJSON(@"error", @{ @"code" : @400, @"message" : @"Bad Request"}),
		[TDFormattedText class], &error);
	TGTestExpectTrue(&outcome, result == nil, "an error answer has no result");
	TGTestExpectTrue(&outcome, [error isKindOfClass:TDError.class], "an error answer is reported as a TDError");
	TGTestExpectEqualInteger(&outcome, error.code, 400, "the error keeps the code TDLib sent");
	TGTestExpectTrue(&outcome, [error.message isEqualToString:@"Bad Request"], "the error keeps the message TDLib sent");

	return outcome;
}

TGTestOutcome TGTypedAnswerTestMismatchedTypeIsADefinedError(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDError *error = nil;
	id result = TDDecodeAnswer(TDFixtureJSON(@"messageExpiredPhoto", @{}), [TDFormattedText class], &error);
	TGTestExpectTrue(&outcome, result == nil, "an answer of another type has no result");
	TGTestExpectEqualInteger(&outcome, error.code, 500, "a mismatched answer is reported with code 500");
	TGTestExpectTrue(&outcome, [error.message isEqualToString:@"TDFormattedText expected @type formattedText, got messageExpiredPhoto"],
			"a mismatched answer names the class it was decoded as, the type it expected and the type it carried");

	return outcome;
}

TGTestOutcome TGTypedAnswerTestUnknownVariantIsADefinedError(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDError *error = nil;
	id result = TDDecodeAnswer(@{@"@type" : @"messageNotAKindTdlibKnows"}, [TDMessageContent class], &error);
	TGTestExpectTrue(&outcome, result == nil,
			"an unknown variant of an abstract result class is not handed to the caller as a result");
	TGTestExpectEqualInteger(&outcome, error.code, 500, "an unknown variant is reported with code 500");
	TGTestExpectTrue(&outcome, [error.message isEqualToString:@"TDMessageContent unsupported variant messageNotAKindTdlibKnows"],
			"an unknown variant names the abstract class and the type it carried");

	return outcome;
}

TGTestOutcome TGTypedAnswerTestNonDictionaryIsADefinedError(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDError *error = nil;
	id result = TDDecodeAnswer((NSDictionary *)@[@"not", @"an", @"answer"], [TDFormattedText class], &error);
	TGTestExpectTrue(&outcome, result == nil, "a non-dictionary answer has no result");
	TGTestExpectEqualInteger(&outcome, error.code, 500, "a non-dictionary answer is reported with code 500");
	TGTestExpectTrue(&outcome, [error.message isEqualToString:@"TDFormattedText expected object, got array"],
			"a non-dictionary answer names the class and the JSON type it carried");

	error = nil;
	result = TDDecodeAnswer(nil, [TDFormattedText class], &error);
	TGTestExpectTrue(&outcome, result == nil && error.code == 500 && [error.message isEqualToString:@"TDFormattedText expected object, got missing"],
			"a nil answer is reported with code 500 and the missing JSON type");

	return outcome;
}

TGTestOutcome TGTypedAnswerTestDecodeRunsOffTheMainThread(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	gTypedAnswerProbeCalls = 0;
	gTypedAnswerProbeOnMain = YES;
	__block BOOL delivered = NO;
	__block BOOL deliveredOnMain = NO;
	__block TDError *delivery = nil;
	TDDeliverAnswer(@{@"@type" : @"probeFixture"}, [TGTypedAnswerProbe class],
		^(id result, TDError *error) {
			deliveredOnMain = [NSThread isMainThread];
			delivery = error;
			delivered = YES;
		});

	TGTestExpectTrue(&outcome, delivered == NO, "the completion is never called before the call returns");
	TGTestExpectTrue(&outcome, TGTypedAnswerWait(^BOOL{ return delivered; }), "the completion is delivered");
	TGTestExpectEqualInteger(&outcome, gTypedAnswerProbeCalls, 1, "the answer is decoded exactly once");
	TGTestExpectTrue(&outcome, gTypedAnswerProbeOnMain == NO, "the answer is decoded off the main thread");
	TGTestExpectTrue(&outcome, deliveredOnMain, "the completion runs on the main thread");
	TGTestExpectEqualInteger(&outcome, delivery.code, 500, "the probe's refusal arrives as a TDError");

	return outcome;
}

TGTestOutcome TGTypedAnswerTestDeliversOnTheMainQueueInArrivalOrder(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSMutableArray *texts = [NSMutableArray array];
	for (NSString *text in @[@"first", @"second", @"third"]) {
		TDDeliverAnswer(TGTypedAnswerFormatted(text), [TDFormattedText class],
			^(id result, TDError *error) {
				[texts addObject:[result text] ?: @"-"];
			});
	}

	TGTestExpectTrue(&outcome, TGTypedAnswerWait(^BOOL{ return texts.count == 3; }), "all three answers are delivered");
	NSArray *arrival = @[@"first", @"second", @"third"];
	TGTestExpectTrue(&outcome, [texts isEqualToArray:arrival],
			"answers are delivered in the order they arrived");

	return outcome;
}

TGTestOutcome TGTypedAnswerTestTypedSendDecodesThroughTheRawSend(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGClient *client = [[TGClient alloc] init];
	TDGetMessage *request = [[TDGetMessage alloc] initWithChatId:1001 messageId:77];
	__block id delivered = nil;
	__block TDError *failure = nil;
	__block BOOL done = NO;
	[client sendFunction:request typedCompletion:^(id result, TDError *error) {
		delivered = result;
		failure = error;
		done = YES;
	}];

	TGTestExpectEqualInteger(&outcome, client.tgTestSentRequests.count, 1,
			"the typed send goes out as one raw request");
	TGTestExpectTrue(&outcome, [client.tgTestSentRequests[0] isEqualToDictionary:[request jsonRepresentation]],
			"the raw request is the request's JSON");

	void (^raw)(NSDictionary *) = client.tgTestSentCompletions[0];
	raw(TDFixtureJSON(@"message", @{ @"id" : @77}));

	TGTestExpectTrue(&outcome, TGTypedAnswerWait(^BOOL{ return done; }), "the typed completion is delivered");
	TGTestExpectTrue(&outcome, [delivered isKindOfClass:TDMessage.class], "the typed completion receives the result class");
	TGTestExpectEqualLongLong(&outcome, [(TDMessage *)delivered identifier], 77, "the result carries the answer's id");
	TGTestExpectTrue(&outcome, failure == nil, "a delivered result carries no error");

	return outcome;
}

TGTestOutcome TGTypedAnswerTestDeadlineSendDecodesThroughTheRawSend(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGClient *client = [[TGClient alloc] init];
	TDGetMessage *request = [[TDGetMessage alloc] initWithChatId:1001 messageId:77];
	__block id delivered = nil;
	__block TDError *failure = nil;
	__block BOOL done = NO;
	[client sendFunction:request deadline:600.0 typedCompletion:^(id result, TDError *error) {
		delivered = result;
		failure = error;
		done = YES;
	}];

	TGTestExpectEqualInteger(&outcome, client.tgTestSentRequests.count, 1,
			"the deadline send goes out as one raw request");
	TGTestExpectTrue(&outcome, [client.tgTestSentRequests[0] isEqualToDictionary:[request jsonRepresentation]],
			"the raw request is the request's JSON");

	void (^raw)(NSDictionary *) = client.tgTestSentCompletions[0];
	raw(TDFixtureJSON(@"message", @{ @"id" : @77}));

	TGTestExpectTrue(&outcome, TGTypedAnswerWait(^BOOL{ return done; }), "the deadline typed completion is delivered");
	TGTestExpectTrue(&outcome, [delivered isKindOfClass:TDMessage.class], "the deadline typed completion receives the result class");
	TGTestExpectEqualLongLong(&outcome, [(TDMessage *)delivered identifier], 77, "the deadline result carries the answer's id");
	TGTestExpectTrue(&outcome, failure == nil, "a delivered deadline result carries no error");

	return outcome;
}

TGTestOutcome TGTypedAnswerTestNilCompletionOnlySends(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGClient *client = [[TGClient alloc] init];
	TDGetMessage *request = [[TDGetMessage alloc] initWithChatId:1001 messageId:77];
	[client sendFunction:request typedCompletion:nil];

	TGTestExpectEqualInteger(&outcome, client.tgTestSentRequests.count, 1, "a nil completion still sends the request");
	TGTestExpectTrue(&outcome, client.tgTestSentCompletions[0] == [NSNull null],
			"a nil completion is sent without a callback");

	return outcome;
}

TGTestOutcome TGTypedAnswerTestMalformedAnswerIsAnExplicitErrorAndAFault(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	[TGDecodeFault clear];
	TDError *error = nil;
	id result = TDDecodeAnswer(TDFixtureJSON(@"formattedText", @{ @"text" : @3}), [TDFormattedText class], &error);
	TGTestExpectTrue(&outcome, result == nil, "a malformed answer has no result, not a defaulted one");
	TGTestExpectEqualInteger(&outcome, error.code, 500, "a malformed answer is reported with code 500");
	TGTestExpectTrue(&outcome, [error.message isEqualToString:@"TDFormattedText.text expected string, got number"],
			"the error names the field and both JSON types");
	NSArray<TGDecodeFaultRecord *> *faults = [TGDecodeFault recentFaults];
	TGTestExpectEqualInteger(&outcome, faults.count, 1, "a malformed answer is recorded as one decode fault");
	TGTestExpectTrue(&outcome, faults.firstObject.source == TGDecodeSourceAnswer &&
			[faults.firstObject.typeName isEqualToString:@"TDFormattedText"],
			"the fault names the answer source and the class the answer was decoded as");

	error = nil;
	result = TDDecodeAnswer(TDFixtureJSON(@"error", @{ @"code" : @400, @"message" : @"Bad Request"}), [TDFormattedText class], &error);
	TGTestExpectTrue(&outcome, result == nil && error.code == 400, "a TDLib error answer is still delivered as its TDError");
	TGTestExpectEqualInteger(&outcome, [TGDecodeFault recentFaults].count, 1, "a TDLib error answer is not a decode fault");

	[TGDecodeFault clear];
	return outcome;
}
