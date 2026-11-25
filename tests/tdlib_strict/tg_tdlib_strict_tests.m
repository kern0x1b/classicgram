#import "tg_tdlib_strict_tests.h"
#import "TDFixtures.h"
#import "TDError.h"
#import "TDFormattedText.h"
#import "TDMessage.h"
#import "TDMessageContent.h"
#import "TDMessageText.h"
#import "TDReplyMarkupInlineKeyboard.h"
#import "TDSticker.h"
#import "TDTextEntity.h"
#import "../support/tg_client_test_double.h"
#import "TGClient+TDSenders.h"

static BOOL TGTDLibStrictWait(BOOL (^condition)(void)) {
	NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:5.0];
	while (!condition() && [deadline timeIntervalSinceNow] > 0)
		[[NSRunLoop mainRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.005]];
	return condition();
}

static TDError *TGTDLibStrictDecode(Class model, id json, id *result) {
	TDError *error = nil;
	*result = [model objectWithJSON:json error:&error];
	return error;
}

static NSDictionary *TGTDLibStrictBoldEntity(id type) {
	return TDFixtureJSON(@"textEntity", @{ @"offset" : @1, @"length" : @1, @"type" : type});
}

TGTestOutcome TGTDLibStrictTestRejectsWrongScalarTypes(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	id result = nil;

	TDError *error = TGTDLibStrictDecode(TDTextEntity.class, TDFixtureJSON(@"textEntity", @{ @"offset" : @"2"}), &result);
	TGTestExpectTrue(&outcome, result == nil && [error.message isEqualToString:@"TDTextEntity.offset expected number, got string"],
			"an int32 field rejects a string and the error names the type, the field and both JSON types");
	TGTestExpectEqualInteger(&outcome, error.code, 500, "a decode error is reported with code 500");

	error = TGTDLibStrictDecode(TDSticker.class, TDFixtureJSON(@"sticker", @{ @"id" : @7}), &result);
	TGTestExpectTrue(&outcome, result == nil && [error.message isEqualToString:@"TDSticker.id expected string, got number"],
			"an int64 field rejects a JSON number: TDLib writes it as a string");

	error = TGTDLibStrictDecode(TDMessage.class, TDFixtureJSON(@"message", @{ @"is_outgoing" : @1}), &result);
	TGTestExpectTrue(&outcome, result == nil && [error.message isEqualToString:@"TDMessage.is_outgoing expected boolean, got number"],
			"a bool field rejects a JSON number");

	error = TGTDLibStrictDecode(TDFormattedText.class, TDFixtureJSON(@"formattedText", @{ @"text" : @3}), &result);
	TGTestExpectTrue(&outcome, result == nil && [error.message isEqualToString:@"TDFormattedText.text expected string, got number"],
			"a string field rejects a JSON number");

	error = TGTDLibStrictDecode(TDFormattedText.class, TDFixtureJSON(@"formattedText", @{ @"text" : [NSNull null]}), &result);
	TGTestExpectTrue(&outcome, result == nil && [error.message isEqualToString:@"TDFormattedText.text expected string, got null"],
			"JSON null is absent only in an object field; in a string field it is a wrong type");

	return outcome;
}

TGTestOutcome TGTDLibStrictTestRejectsWrongContainerAndObjectTypes(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	id result = nil;

	TDError *error = TGTDLibStrictDecode(TDFormattedText.class, TDFixtureJSON(@"formattedText", @{ @"entities" : @"none"}), &result);
	TGTestExpectTrue(&outcome, result == nil && [error.message isEqualToString:@"TDFormattedText.entities expected array, got string"],
			"a vector field rejects a string");

	error = TGTDLibStrictDecode(TDFormattedText.class, TDFixtureJSON(@"formattedText", @{ @"entities" : @[@"textEntity"]}), &result);
	TGTestExpectTrue(&outcome, result == nil && [error.message isEqualToString:@"TDFormattedText.entities[0] expected object, got string"],
			"an element of a vector is checked against the element type and named by its index");

	error = TGTDLibStrictDecode(TDTextEntity.class, TGTDLibStrictBoldEntity(@"bold"), &result);
	TGTestExpectTrue(&outcome, result == nil && [error.message isEqualToString:@"TDTextEntity.type expected object, got string"],
			"an object field rejects a string");

	error = TGTDLibStrictDecode(TDTextEntity.class, TDFixtureJSON(@"textEntity", @{ @"offset" : @0, @"length" : @0, @"type" : @{@"@type" : @"bold"}}), &result);
	TGTestExpectTrue(&outcome, result == nil && [error.message isEqualToString:@"TDTextEntity.type: TDTextEntityType unsupported variant bold"],
			"an abstract object field names the unknown variant it was given");

	error = TGTDLibStrictDecode(TDTextEntity.class, TDFixtureJSON(@"formattedText", @{}), &result);
	TGTestExpectTrue(&outcome, result == nil && [error.message isEqualToString:@"TDTextEntity expected @type textEntity, got formattedText"],
			"a constructor rejects an object whose @type is another constructor");

	return outcome;
}

TGTestOutcome TGTDLibStrictTestMissingFieldFails(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	id result = nil;

	TDError *error = TGTDLibStrictDecode(TDFormattedText.class, @{@"@type" : @"formattedText", @"entities" : @[]}, &result);
	TGTestExpectTrue(&outcome, result == nil && [error.message isEqualToString:@"TDFormattedText is missing field text"],
			"a missing string field fails the decode with its name; nothing is defaulted");

	error = TGTDLibStrictDecode(TDFormattedText.class, @{@"@type" : @"formattedText", @"text" : @""}, &result);
	TGTestExpectTrue(&outcome, result == nil && [error.message isEqualToString:@"TDFormattedText is missing field entities"],
			"a missing vector field fails the decode with its name; nothing is defaulted");

	error = TGTDLibStrictDecode(TDTextEntity.class, @{@"@type" : @"textEntity", @"offset" : @0, @"type" : [NSNull null]}, &result);
	TGTestExpectTrue(&outcome, result == nil && [error.message isEqualToString:@"TDTextEntity is missing field length"],
			"a missing int32 field fails the decode with its name; it is not zero");

	error = TGTDLibStrictDecode(TDSticker.class, TDFixtureJSON(@"sticker", @{ @"thumbnail" : [NSNull null]}), &result);
	TDSticker *sticker = result;
	TGTestExpectTrue(&outcome, error == nil && sticker != nil && sticker.thumbnail == nil,
			"JSON null in an object field is an absent object");
	TGTestExpectEqualLongLong(&outcome, sticker.identifier, 0, "an absent int64 field is zero");

	return outcome;
}

TGTestOutcome TGTDLibStrictTestAbsentObjectFieldIsNil(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	id result = nil;

	TDError *error = TGTDLibStrictDecode(TDSticker.class, TDFixtureJSON(@"sticker", @{}), &result);
	TDSticker *sticker = result;
	TGTestExpectTrue(&outcome, error == nil && sticker != nil && sticker.thumbnail == nil,
			"an absent object field is valid and reads as nil, as TDLib omits an absent optional object");

	NSMutableDictionary *json = [TDFixtureJSON(@"textEntity", @{}) mutableCopy];
	[json removeObjectForKey:@"type"];
	error = TGTDLibStrictDecode(TDTextEntity.class, json, &result);
	TDTextEntity *entity = result;
	TGTestExpectTrue(&outcome, error == nil && entity != nil && entity.type == nil,
			"an absent object field beside present scalars is valid and reads as nil");

	json = [TDFixtureJSON(@"textEntity", @{}) mutableCopy];
	[json removeObjectsForKeys:@[@"type", @"length"]];
	error = TGTDLibStrictDecode(TDTextEntity.class, json, &result);
	TGTestExpectTrue(&outcome, result == nil && [error.message isEqualToString:@"TDTextEntity is missing field length"],
			"an absent scalar still fails the decode, even beside an absent object");

	return outcome;
}

TGTestOutcome TGTDLibStrictTestAcceptsInt64Strings(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	id result = nil;

	TDError *error = TGTDLibStrictDecode(TDSticker.class, TDFixtureJSON(@"sticker", @{ @"id" : @"9223372036854770000", @"set_id" : @"-5"}), &result);
	TDSticker *sticker = result;
	TGTestExpectTrue(&outcome, error == nil, "int64 fields accept TDLib's decimal strings");
	TGTestExpectTrue(&outcome, sticker.identifier == 9223372036854770000LL, "a decimal string keeps every digit of an int64");
	TGTestExpectTrue(&outcome, sticker.setId == -5, "a negative decimal string is read as a negative int64");

	return outcome;
}

TGTestOutcome TGTDLibStrictTestRejectsUnknownVariants(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	id result = nil;

	TDError *error = TGTDLibStrictDecode(TDMessageContent.class, @{@"@type" : @"messageContentNotKnown"}, &result);
	TGTestExpectTrue(&outcome, result == nil && [error.message isEqualToString:@"TDMessageContent unsupported variant messageContentNotKnown"],
			"an unknown variant of an abstract type is an explicit unsupported-variant error");

	error = TGTDLibStrictDecode(TDMessageContent.class, @{}, &result);
	TGTestExpectTrue(&outcome, result == nil && [error.message isEqualToString:@"TDMessageContent unsupported variant missing @type"],
			"an abstract object without a @type is an explicit unsupported-variant error");

	error = TGTDLibStrictDecode(TDMessage.class, TDFixtureJSON(@"message", @{ @"content" : @{@"@type" : @"messageContentNotKnown"}}), &result);
	TGTestExpectTrue(&outcome, result == nil && [error.message isEqualToString:@"TDMessage.content: TDMessageContent unsupported variant messageContentNotKnown"],
			"an unknown variant inside a field is reported with the path of that field");

	return outcome;
}

TGTestOutcome TGTDLibStrictTestReportsNestedFieldPaths(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	id result = nil;

	TDError *error = TGTDLibStrictDecode(TDFormattedText.class, TDFixtureJSON(@"formattedText", @{ @"entities" : @[TGTDLibStrictBoldEntity(@"bold")]}), &result);
	TGTestExpectTrue(&outcome, result == nil && [error.message isEqualToString:@"TDFormattedText.entities[0]: TDTextEntity.type expected object, got string"],
			"a nested error names the parent field and index, then the child field");

	NSDictionary *content = TDFixtureJSON(@"messageText", @{ @"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"x", @"entities" : @[TGTDLibStrictBoldEntity(@"bold")]})});
	error = TGTDLibStrictDecode(TDMessageContent.class, content, &result);
	TGTestExpectTrue(&outcome, result == nil && [error.message isEqualToString:@"TDMessageText.text: TDFormattedText.entities[0]: TDTextEntity.type expected object, got string"],
			"a path is built through every level, from the variant down to the bad field");

	return outcome;
}

TGTestOutcome TGTDLibStrictTestReportsMatrixCellPaths(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	id result = nil;

	TDError *error = TGTDLibStrictDecode(TDReplyMarkupInlineKeyboard.class, TDFixtureJSON(@"replyMarkupInlineKeyboard", @{ @"rows" : @[@"text"] }), &result);
	TGTestExpectTrue(&outcome, result == nil && [error.message isEqualToString:@"TDReplyMarkupInlineKeyboard.rows[0] expected array, got string"],
		"a matrix row that is not an array names its row index");

	error = TGTDLibStrictDecode(TDReplyMarkupInlineKeyboard.class, TDFixtureJSON(@"replyMarkupInlineKeyboard", @{ @"rows" : @[@[@"text"]] }), &result);
	TGTestExpectTrue(&outcome, result == nil && [error.message isEqualToString:@"TDReplyMarkupInlineKeyboard.rows[0][0] expected object, got string"],
		"a bad matrix cell names both its row and column index");

	return outcome;
}

TGTestOutcome TGTDLibStrictTestSenderDeliversDecodeErrors(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGClient *client = [[TGClient alloc] init];
	__block BOOL done = NO;
	__block TDMessage *result = nil;
	__block TDError *error = nil;
	[client tdGetMessageWithChatId:1001 messageId:77 completion:^(TDMessage *message, TDError *failure) {
		result = message;
		error = failure;
		done = YES;
	}];
	void (^raw)(NSDictionary *) = client.tgTestSentCompletions[0];
	raw(TDFixtureJSON(@"message", @{ @"is_outgoing" : @1}));
	TGTestExpectTrue(&outcome, TGTDLibStrictWait(^BOOL{ return done; }), "the sender delivers its completion on the main queue");
	TGTestExpectTrue(&outcome, result == nil && [error.message isEqualToString:@"TDMessage.is_outgoing expected boolean, got number"],
			"a decode failure reaches the completion as its TDError, with no defaulted object");

	__block BOOL secondDone = NO;
	__block TDMessage *decoded = nil;
	__block TDError *secondError = nil;
	[client tdGetMessageWithChatId:1001 messageId:78 completion:^(TDMessage *message, TDError *failure) {
		decoded = message;
		secondError = failure;
		secondDone = YES;
	}];
	void (^second)(NSDictionary *) = client.tgTestSentCompletions[1];
	second(TDFixtureJSON(@"message", @{ @"id" : @5000000001, @"is_outgoing" : @YES}));
	TGTestExpectTrue(&outcome, TGTDLibStrictWait(^BOOL{ return secondDone; }), "a valid answer is delivered too");
	TGTestExpectTrue(&outcome, secondError == nil && decoded.identifier == 5000000001LL && decoded.isOutgoing,
			"a valid answer arrives as a decoded object with no error");

	return outcome;
}
