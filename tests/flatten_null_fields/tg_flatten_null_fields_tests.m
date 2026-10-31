#import "tg_flatten_null_fields_tests.h"
#import "TDFixtures.h"

#import "../support/tg_flatten_message_fixture.h"
#import "../../src/Wire/Flatten/TGFlattenMessages.h"
#import "TGMessageModel.h"

static void TGFlattenNullFieldsSet(NSMutableDictionary *dict, NSString *key, id value) {
	if (value)
		dict[key] = value;
	else
		[dict removeObjectForKey:key];
}

static NSMutableDictionary *TGFlattenNullFieldsBaseMessage(void) {
	return [TDFixtureJSON(@"message", @{
		@"id" : @5000000002,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @NO,
		@"date" : @1700000000,
		@"content" : TDFixtureJSON(@"messageText", @{
			@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"hello world", @"entities" : @[]}),
		}),
	}) mutableCopy];
}

static NSMutableDictionary *TGFlattenNullFieldsForwardInfo(id origin) {
	NSMutableDictionary *forward = [TDFixtureJSON(@"messageForwardInfo", @{
		@"date" : @1700000000,
		@"public_service_announcement_type" : @"",
	}) mutableCopy];
	TGFlattenNullFieldsSet(forward, @"origin", origin);
	return forward;
}

static NSDictionary *TGFlattenNullFieldsFlatten(NSDictionary *message) {
	return TGFlattenMessage(message, TGFlattenMessageFixtureContext());
}

static BOOL TGFlattenNullFieldsSameResult(NSDictionary *first, NSDictionary *second) {
	if (!first || !second)
		return first == second;
	NSMutableDictionary *flatFirst = [first mutableCopy];
	NSMutableDictionary *flatSecond = [second mutableCopy];
	[flatFirst removeObjectForKey:TGMessageModelKey];
	[flatSecond removeObjectForKey:TGMessageModelKey];
	return [flatFirst isEqualToDictionary:flatSecond];
}

static TGTestOutcome TGFlattenNullFieldsExpectSameAsAbsent(NSMutableDictionary *withNull,
		NSMutableDictionary *withoutField, const char *description) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	NSDictionary *tolerated = TGFlattenNullFieldsFlatten(withNull);
	NSDictionary *absent = TGFlattenNullFieldsFlatten(withoutField);
	TGTestExpectTrue(&outcome, TGFlattenNullFieldsSameResult(tolerated, absent), description);
	return outcome;
}

TGTestOutcome TGFlattenNullFieldsTestNullContentReadsAsAbsent(void) {
	NSMutableDictionary *withNull = TGFlattenNullFieldsBaseMessage();
	withNull[@"content"] = [NSNull null];
	NSMutableDictionary *withoutField = TGFlattenNullFieldsBaseMessage();
	[withoutField removeObjectForKey:@"content"];
	return TGFlattenNullFieldsExpectSameAsAbsent(withNull, withoutField,
			"a null content must flatten as a message without content, not raise");
}

TGTestOutcome TGFlattenNullFieldsTestNullForwardInfoReadsAsAbsent(void) {
	NSMutableDictionary *withNull = TGFlattenNullFieldsBaseMessage();
	withNull[@"forward_info"] = [NSNull null];
	NSMutableDictionary *withoutField = TGFlattenNullFieldsBaseMessage();
	return TGFlattenNullFieldsExpectSameAsAbsent(withNull, withoutField,
			"a null forward_info must flatten as an unforwarded message, not raise");
}

TGTestOutcome TGFlattenNullFieldsTestNullForwardOriginReadsAsAbsent(void) {
	NSMutableDictionary *withNull = TGFlattenNullFieldsBaseMessage();
	withNull[@"forward_info"] = TGFlattenNullFieldsForwardInfo([NSNull null]);
	NSMutableDictionary *withoutField = TGFlattenNullFieldsBaseMessage();
	withoutField[@"forward_info"] = TGFlattenNullFieldsForwardInfo(nil);
	return TGFlattenNullFieldsExpectSameAsAbsent(withNull, withoutField,
			"a null forward origin must flatten as a forward without an origin, not raise");
}

TGTestOutcome TGFlattenNullFieldsTestNullForwardAuthorSignatureDoesNotCrash(void) {
	NSMutableDictionary *origin = [TDFixtureJSON(@"messageOriginChannel", @{ @"chat_id" : @-1001})
			mutableCopy];
	TGFlattenNullFieldsSet(origin, @"author_signature", [NSNull null]);
	NSMutableDictionary *withNull = TGFlattenNullFieldsBaseMessage();
	withNull[@"forward_info"] = TGFlattenNullFieldsForwardInfo(origin);
	NSMutableDictionary *absentOrigin = [origin mutableCopy];
	[absentOrigin removeObjectForKey:@"author_signature"];
	NSMutableDictionary *withoutField = TGFlattenNullFieldsBaseMessage();
	withoutField[@"forward_info"] = TGFlattenNullFieldsForwardInfo(absentOrigin);
	return TGFlattenNullFieldsExpectSameAsAbsent(withNull, withoutField,
			"a null author signature on a channel origin must not raise");
}

TGTestOutcome TGFlattenNullFieldsTestNullReplyToReadsAsAbsent(void) {
	NSMutableDictionary *withNull = TGFlattenNullFieldsBaseMessage();
	withNull[@"reply_to"] = [NSNull null];
	NSMutableDictionary *withoutField = TGFlattenNullFieldsBaseMessage();
	return TGFlattenNullFieldsExpectSameAsAbsent(withNull, withoutField,
			"a null reply_to must flatten as a message that replies to nothing, not raise");
}

TGTestOutcome TGFlattenNullFieldsTestNullSuggestedPostStateReadsAsAbsent(void) {
	NSMutableDictionary *withNull = TGFlattenNullFieldsBaseMessage();
	withNull[@"suggested_post_info"] = [@{@"state" : [NSNull null], @"price" : TDFixtureJSON(@"suggestedPostPriceStar", @{ @"star_count" : @5})} mutableCopy];
	NSMutableDictionary *withoutField = TGFlattenNullFieldsBaseMessage();
	withoutField[@"suggested_post_info"] = [@{@"price" : TDFixtureJSON(@"suggestedPostPriceStar", @{ @"star_count" : @5})} mutableCopy];
	return TGFlattenNullFieldsExpectSameAsAbsent(withNull, withoutField,
			"a null suggested post state must read as an absent state, not raise");
}

TGTestOutcome TGFlattenNullFieldsTestNullChecklistTasksReadsAsAbsent(void) {
	NSMutableDictionary *withNull = TGFlattenNullFieldsBaseMessage();
	withNull[@"content"] = [TDFixtureJSON(@"messageChecklist", @{
		@"list" : [TDFixtureJSON(@"checklist", @{ @"title" : @{@"text" : @"Todo"}, @"tasks" : [NSNull null]}) mutableCopy],
	}) mutableCopy];
	NSMutableDictionary *withoutField = TGFlattenNullFieldsBaseMessage();
	withoutField[@"content"] = [TDFixtureJSON(@"messageChecklist", @{
		@"list" : [TDFixtureJSON(@"checklist", @{ @"title" : @{@"text" : @"Todo"}}) mutableCopy],
	}) mutableCopy];
	return TGFlattenNullFieldsExpectSameAsAbsent(withNull, withoutField,
			"a null checklist task list must read as an empty list, not raise");
}

TGTestOutcome TGFlattenNullFieldsTestNullReactionsReadsAsAbsent(void) {
	NSMutableDictionary *withNull = TGFlattenNullFieldsBaseMessage();
	withNull[@"interaction_info"] = [TDFixtureJSON(@"messageInteractionInfo", @{ @"forward_count" : @3, @"reactions" : [NSNull null]}) mutableCopy];
	NSMutableDictionary *withoutField = TGFlattenNullFieldsBaseMessage();
	withoutField[@"interaction_info"] = [TDFixtureJSON(@"messageInteractionInfo", @{ @"forward_count" : @3}) mutableCopy];
	return TGFlattenNullFieldsExpectSameAsAbsent(withNull, withoutField,
			"null reactions must produce no reaction chips, not raise");
}

TGTestOutcome TGFlattenNullFieldsTestNumericTypeNameReadsAsAbsent(void) {
	NSMutableDictionary *withNumber = TGFlattenNullFieldsBaseMessage();
	withNumber[@"content"] = [@{@"@type" : @7, @"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"hello world", @"entities" : @[]})} mutableCopy];
	NSMutableDictionary *withoutType = TGFlattenNullFieldsBaseMessage();
	withoutType[@"content"] = [@{@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"hello world", @"entities" : @[]})} mutableCopy];
	return TGFlattenNullFieldsExpectSameAsAbsent(withNumber, withoutType,
			"a numeric @type must read as an unknown type, not raise");
}

TGTestOutcome TGFlattenNullFieldsTestNullTypeNameReadsAsAbsent(void) {
	NSMutableDictionary *withNull = TGFlattenNullFieldsBaseMessage();
	withNull[@"content"] = [@{@"@type" : [NSNull null], @"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"hello world", @"entities" : @[]})} mutableCopy];
	NSMutableDictionary *withoutType = TGFlattenNullFieldsBaseMessage();
	withoutType[@"content"] = [@{@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"hello world", @"entities" : @[]})} mutableCopy];
	return TGFlattenNullFieldsExpectSameAsAbsent(withNull, withoutType,
			"a null @type must read as an unknown type, not raise");
}
