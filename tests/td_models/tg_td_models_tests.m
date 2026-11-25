#import "tg_td_models_tests.h"
#import "TDFixtures.h"
#import <Foundation/Foundation.h>
#import "TDRegistry.h"
#import "TDMessage.h"
#import "TDMessageText.h"
#import "TDMessageContent.h"
#import "TDMessageSender.h"
#import "TDMessageSenderUser.h"
#import "TDFormattedText.h"
#import "TDTextEntity.h"
#import "TDTextEntityType.h"
#import "TDTextEntityTypeBold.h"
#import "TDMinithumbnail.h"
#import "TDGetChat.h"
#import "TDChat.h"
#import "TDUpdate.h"
#import "TDUpdateNewMessage.h"
#import "TDError.h"

static NSDictionary *TGTDTextMessageJSON(void) {
	return TDFixtureJSON(@"message", @{
		@"id" : @5000000001,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @1001}),
		@"chat_id" : @2001,
		@"is_outgoing" : @YES,
		@"date" : @1700000000,
		@"content" : TDFixtureJSON(@"messageText", @{
			@"text" : TDFixtureJSON(@"formattedText", @{
				@"text" : @"hello world",
				@"entities" : @[
					TDFixtureJSON(@"textEntity", @{ @"offset" : @0, @"length" : @5,
					  @"type" : TDFixtureJSON(@"textEntityTypeBold", @{})}),
				],
			}),
		}),
	});
}

TGTestOutcome TGTDModelsTestDecodesATextMessageIntoTypedObjects(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDMessage *message = [TDMessage objectWithJSON:TGTDTextMessageJSON()];

	TGTestExpectTrue(&outcome, message != nil, "a well-formed message must decode to an object");
	TGTestExpectEqualLongLong(&outcome, message.identifier, 5000000001LL,
			"the id field must be read as a 64-bit integer");
	TGTestExpectEqualLongLong(&outcome, message.chatId, 2001, "snake_case keys must map to camelCase properties");
	TGTestExpectTrue(&outcome, message.isOutgoing, "a boolean field must be read as a BOOL");
	TGTestExpectTrue(&outcome, [message.senderId isKindOfClass:[TDMessageSenderUser class]],
			"an abstract field must decode to the concrete subclass named by @type");
	TGTestExpectEqualInteger(&outcome, message.senderId.kind, TDMessageSenderKindMessageSenderUser,
			"the kind of a decoded variant must name its constructor");
	TGTestExpectEqualLongLong(&outcome, [(TDMessageSenderUser *)message.senderId userId], 1001,
			"a field of the concrete subclass must be readable after the cast");
	TGTestExpectEqualInteger(&outcome, message.content.kind, TDMessageContentKindMessageText,
			"the message content must report the messageText kind");

	TDMessageText *content = (TDMessageText *)message.content;
	TGTestExpectTrue(&outcome, [content.text.text isEqualToString:@"hello world"],
			"nested objects must decode all the way down");
	TGTestExpectEqualInteger(&outcome, content.text.entities.count, 1, "an array of objects must decode");
	TDTextEntity *entity = content.text.entities.firstObject;
	TGTestExpectEqualInteger(&outcome, entity.length, 5, "an int32 field must be read");
	TGTestExpectEqualInteger(&outcome, entity.type.kind, TDTextEntityTypeKindTextEntityTypeBold,
			"an entity type must decode to its variant");
	TGTestExpectTrue(&outcome, !message.isUnknown && !content.isUnknown, "known types are never flagged unknown");

	return outcome;
}

TGTestOutcome TGTDModelsTestKeepsAnUnknownVariantAsItsBaseType(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *future = @{@"@type" : @"messageFutureThing", @"payload" : @42};
	TDMessageContent *content = [TDMessageContent objectWithJSON:future];

	TGTestExpectTrue(&outcome, content != nil, "an unknown variant of an abstract type must still decode");
	TGTestExpectTrue(&outcome, content.isUnknown, "it must be flagged unknown");
	TGTestExpectEqualInteger(&outcome, content.kind, TDMessageContentKindUnknown, "its kind must be Unknown");
	TGTestExpectTrue(&outcome, [content.typeName isEqualToString:@"messageFutureThing"],
			"the original type name must be kept");
	TGTestExpectTrue(&outcome, [content.rawJSON isEqualToDictionary:future], "the raw JSON must be kept intact");
	TGTestExpectTrue(&outcome, [[content jsonRepresentation] isEqualToDictionary:future],
			"an unknown object must encode back to what arrived");

	return outcome;
}

TGTestOutcome TGTDModelsTestKeepsTheDecodedJSONOfEveryObject(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *json = TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @42});
	TDMessageSender *sender = [TDMessageSender objectWithJSON:json];
	TGTestExpectTrue(&outcome, sender.kind == TDMessageSenderKindMessageSenderUser,
			"a typed sender must decode to its concrete kind");
	TGTestExpectTrue(&outcome, !sender.isUnknown, "a typed object must not be reported as unknown");
	TGTestExpectTrue(&outcome, [sender.rawJSON isEqualToDictionary:json],
			"a typed object must keep the JSON it was decoded from");

	TDMessageContent *future = [TDMessageContent objectWithJSON:@{@"@type" : @"messageFutureKind", @"x" : @1}];
	TGTestExpectTrue(&outcome, future.isUnknown, "an unknown variant must be reported as unknown");
	TGTestExpectTrue(&outcome, [future.rawJSON[@"x"] integerValue] == 1,
			"an unknown variant must keep its JSON");

	return outcome;
}

TGTestOutcome TGTDModelsTestRefusesAMismatchedConcreteType(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *chatSender = TDFixtureJSON(@"messageSenderChat", @{ @"chat_id" : @7});

	TGTestExpectTrue(&outcome, [TDMessageSenderUser objectWithJSON:chatSender] == nil,
			"asking for one concrete type and receiving another must yield nil, not the wrong object");
	TGTestExpectTrue(&outcome, [TDFormattedText objectWithJSON:@"text"] == nil, "a non-dictionary must yield nil");
	TGTestExpectTrue(&outcome, [TDFormattedText objectWithJSON:nil] == nil, "nil must yield nil");
	TGTestExpectTrue(&outcome, [TDFormattedText objectWithJSON:@{}] == nil,
			"a concrete type with no @type must yield nil");
	TGTestExpectTrue(&outcome, [TDMessageContent objectWithJSON:@{}].isUnknown,
			"an abstract type with no @type must decode as unknown");

	return outcome;
}

TGTestOutcome TGTDModelsTestReadsInt64FromAStringWithoutLoss(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDMessageSenderUser *asString = [TDMessageSenderUser objectWithJSON:
			TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @"9007199254740993"})];
	TDMessageSenderUser *asNumber = [TDMessageSenderUser objectWithJSON:
			TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @9007199254740993LL})];
	TDMessageSenderUser *missing = [TDMessageSenderUser objectWithJSON:TDFixtureJSON(@"messageSenderUser", @{})];

	TGTestExpectEqualLongLong(&outcome, asString.userId, 9007199254740993LL,
			"an integer sent as a decimal string must keep every bit above 2^53");
	TGTestExpectEqualLongLong(&outcome, asNumber.userId, 9007199254740993LL, "a plain number must keep every bit too");
	TGTestExpectEqualLongLong(&outcome, missing.userId, 0, "a missing integer must read as zero");

	return outcome;
}

TGTestOutcome TGTDModelsTestDecodesBytesFromBase64(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDMinithumbnail *thumbnail = [TDMinithumbnail objectWithJSON:
			TDFixtureJSON(@"minithumbnail", @{ @"width" : @40, @"height" : @30, @"data" : @"AQID"})];
	unsigned char expected[] = {1, 2, 3};

	TGTestExpectTrue(&outcome, [thumbnail.data isEqualToData:[NSData dataWithBytes:expected length:3]],
			"a bytes field must be base64-decoded");
	TDMinithumbnail *empty = [TDMinithumbnail objectWithJSON:TDFixtureJSON(@"minithumbnail", @{})];
	TGTestExpectTrue(&outcome, empty.data != nil && empty.data.length == 0,
			"a missing bytes field must be empty data, never nil");

	return outcome;
}

TGTestOutcome TGTDModelsTestEncodesAFunctionRequest(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDGetChat *request = [[TDGetChat alloc] initWithChatId:12345];
	NSDictionary *expected = @{@"@type" : @"getChat", @"chat_id" : @12345};

	TGTestExpectTrue(&outcome, [[request jsonRepresentation] isEqualToDictionary:expected],
			"a request must encode its @type and snake_case fields");
	TGTestExpectTrue(&outcome, [TDGetChat resultClass] == [TDChat class],
			"a request must name the class its answer decodes to");

	return outcome;
}

TGTestOutcome TGTDModelsTestEncodesNestedObjectsAndArrays(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDTextEntity *entity = [[TDTextEntity alloc] initWithOffset:2 length:3 type:[[TDTextEntityTypeBold alloc] init]];
	TDFormattedText *text = [[TDFormattedText alloc] initWithText:@"abcdef" entities:@[entity]];

	NSDictionary *expected = TDFixtureJSON(@"formattedText", @{
		@"text" : @"abcdef",
		@"entities" : @[TDFixtureJSON(@"textEntity", @{
			@"offset" : @2,
			@"length" : @3,
			@"type" : TDFixtureJSON(@"textEntityTypeBold", @{}),
		})],
	});
	TGTestExpectTrue(&outcome, [[text jsonRepresentation] isEqualToDictionary:expected],
			"nested objects and arrays must encode to the dictionary TDLib expects");

	return outcome;
}

TGTestOutcome TGTDModelsTestRoundTripsFormattedText(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDTextEntity *entity = [[TDTextEntity alloc] initWithOffset:1 length:4 type:[[TDTextEntityTypeBold alloc] init]];
	TDFormattedText *original = [[TDFormattedText alloc] initWithText:@"héllo" entities:@[entity]];

	TDFormattedText *decoded = [TDFormattedText objectWithJSON:[original jsonRepresentation]];

	TGTestExpectTrue(&outcome, [decoded.text isEqualToString:@"héllo"], "the text must survive a round trip");
	TGTestExpectEqualInteger(&outcome, decoded.entities.count, 1, "the entity array must survive a round trip");
	TGTestExpectEqualInteger(&outcome, [decoded.entities.firstObject offset], 1, "an entity offset must survive");
	TGTestExpectEqualInteger(&outcome, [[decoded.entities.firstObject type] kind],
			TDTextEntityTypeKindTextEntityTypeBold, "an entity type must survive");
	TGTestExpectTrue(&outcome, [[decoded jsonRepresentation] isEqualToDictionary:[original jsonRepresentation]],
			"encoding the decoded object must reproduce the original encoding");

	return outcome;
}

TGTestOutcome TGTDModelsTestDecodesAnUpdateAndAnError(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDUpdate *update = [TDUpdate objectWithJSON:TDFixtureJSON(@"updateNewMessage", @{ @"message" : TGTDTextMessageJSON()})];
	TGTestExpectTrue(&outcome, [update isKindOfClass:[TDUpdateNewMessage class]],
			"an update must decode to its own class");
	TGTestExpectEqualInteger(&outcome, update.kind, TDUpdateKindUpdateNewMessage, "an update must report its kind");
	TGTestExpectEqualLongLong(&outcome, [(TDUpdateNewMessage *)update message].identifier, 5000000001LL,
			"an update must carry its decoded payload");

	TDError *error = [TDError objectWithJSON:TDFixtureJSON(@"error", @{ @"code" : @400, @"message" : @"Bad Request"})];
	TGTestExpectEqualInteger(&outcome, error.code, 400, "an error must carry its code");
	TGTestExpectTrue(&outcome, [error.message isEqualToString:@"Bad Request"], "an error must carry its message");

	TDUpdate *future = [TDUpdate objectWithJSON:@{@"@type" : @"updateSomethingNewer"}];
	TGTestExpectTrue(&outcome, future.isUnknown && future.kind == TDUpdateKindUnknown,
			"an update this build does not know must be flagged, not dropped");

	return outcome;
}

TGTestOutcome TGTDModelsTestEveryRegisteredTypeDecodesFromItsBareName(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *names = TDAllTypeNames();
	TGTestExpectTrue(&outcome, names.count > 1500, "the registry must list the whole decodable schema");

	NSInteger wrongClass = 0;
	NSInteger unknown = 0;
	for (NSString *name in names) {
		TDObject *object = [TDObject objectWithJSON:@{@"@type" : name}];
		if (!object || [object class] != TDClassForTypeName(name))
			wrongClass++;
		else if (object.isUnknown)
			unknown++;
	}
	TGTestExpectEqualInteger(&outcome, wrongClass, 0, "every registered name must decode to its registered class");
	TGTestExpectEqualInteger(&outcome, unknown, 0, "a registered type must never be flagged unknown");

	return outcome;
}

TGTestOutcome TGTDModelsTestClassLookupRejectsNamesOutsideTheSchema(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TDClassForTypeName(@"messageText") isSubclassOfClass:[TDMessageContent class]],
			"a registered name must give its class");
	NSString *withNul = [@"messageText" stringByAppendingFormat:@"%C%@", (unichar)0, @"junk"];
	NSArray *strangers = @[ @"", @"messageTex", @"messageTextual", @"MessageText", @"zzzNotInTheSchema", @"ümessage", withNul ];
	NSInteger resolved = 0;
	for (NSString *name in strangers)
		if (TDClassForTypeName(name))
			resolved++;
	TGTestExpectEqualInteger(&outcome, resolved, 0, "a name outside the schema must give no class");

	NSArray *names = TDAllTypeNames();
	NSInteger outOfOrder = 0;
	for (NSUInteger index = 1; index < names.count; index++)
		if ([names[index - 1] compare:names[index] options:NSLiteralSearch] != NSOrderedAscending)
			outOfOrder++;
	TGTestExpectEqualInteger(&outcome, outOfOrder, 0, "the type table must be strictly ascending for the search");

	return outcome;
}

TGTestOutcome TGTDModelsTestKindLookupRejectsAnEmbeddedNul(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *withNul = [@"messageText" stringByAppendingFormat:@"%C%@", (unichar)0, @"junk"];
	TGTestExpectEqualInteger(&outcome, TDMessageContentKindForTypeName(withNul), TDMessageContentKindUnknown,
			"a name with an embedded NUL must not match the name before it");
	TGTestExpectEqualInteger(&outcome, TDMessageContentKindForTypeName(@"messageText"), TDMessageContentKindMessageText,
			"the plain name must still give its kind");

	return outcome;
}

TGTestOutcome TGTDModelsTestKindIsKnownFromTheTypeNameAlone(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectEqualInteger(&outcome, TDUpdateKindForTypeName(@"updateNewMessage"), TDUpdateKindUpdateNewMessage,
			"a known update name must give its kind without decoding anything");
	TGTestExpectEqualInteger(&outcome, TDUpdateKindForTypeName(@"updateSomethingNewer"), TDUpdateKindUnknown,
			"an update name this build lacks must give Unknown");
	TGTestExpectEqualInteger(&outcome, TDUpdateKindForTypeName(nil), TDUpdateKindUnknown, "nil must give Unknown");
	TGTestExpectEqualInteger(&outcome, TDUpdateKindForTypeName(@""), TDUpdateKindUnknown, "an empty name must give Unknown");
	TGTestExpectEqualInteger(&outcome, TDUpdateKindForTypeName(@"message"), TDUpdateKindUnknown,
			"the name of a type that is not an update must give Unknown");
	TGTestExpectEqualInteger(&outcome, TDMessageContentKindForTypeName(@"messageText"), TDMessageContentKindMessageText,
			"every abstract type has its own lookup");

	NSInteger mismatches = 0;
	NSInteger updates = 0;
	for (NSString *name in TDAllTypeNames()) {
		Class cls = TDClassForTypeName(name);
		if (![cls isSubclassOfClass:[TDUpdate class]])
			continue;
		updates++;
		TDUpdate *decoded = [TDUpdate objectWithJSON:@{@"@type" : name}];
		if (TDUpdateKindForTypeName(name) != decoded.kind || decoded.kind == TDUpdateKindUnknown)
			mismatches++;
	}
	TGTestExpectTrue(&outcome, updates > 100, "the registry must hold the updates");
	TGTestExpectEqualInteger(&outcome, mismatches, 0,
			"the kind found from the name must equal the kind of the decoded object, for every update");

	return outcome;
}
