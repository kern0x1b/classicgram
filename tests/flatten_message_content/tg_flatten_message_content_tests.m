#import "tg_flatten_message_content_tests.h"
#import "TDFixtures.h"
#import "../../src/Wire/Flatten/TGFlattenMessageContent.h"
#import "../../src/Wire/Message/TGMessageModel.h"
#import "TDLib.h"
#import <Foundation/Foundation.h>

TGTestOutcome TGFlattenMessageContentTestHasMediaInfoForMediaKinds(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray<NSString *> *mediaKinds = @[
		@"messagePhoto", @"messageVideo", @"messageAnimation", @"messageDocument", @"messageAudio",
		@"messageVoiceNote", @"messageVideoNote", @"messageSticker", @"messageAnimatedEmoji",
	];
	for (NSString *kind in mediaKinds) {
		TDMessage *message = [TDMessage objectWithJSON:@{@"content" : @{@"@type" : kind}}];
		TGTestExpectTrue(&outcome, TGMCHasMediaInfo(message),
				"every media content kind must report media info, so the caption action is offered");
	}

	return outcome;
}

TGTestOutcome TGFlattenMessageContentTestHasNoMediaInfoForOtherContent(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDMessage *text = [TDMessage objectWithJSON:@{@"content" : TDFixtureJSON(@"messageText", @{ @"text" : @{@"text" : @"hi"}})}];
	TGTestExpectTrue(&outcome, !TGMCHasMediaInfo(text),
			"a content kind with no media mapping, such as messageText, must report no media info");
	TGTestExpectTrue(&outcome, !TGMCHasMediaInfo([TDMessage objectWithJSON:@{@"content" : @{}}]),
			"an empty content dictionary must report no media info, not crash");
	TGTestExpectTrue(&outcome, !TGMCHasMediaInfo(nil),
			"a nil message must report no media info, not crash");
	TGTestExpectTrue(&outcome, !TGMCHasMediaInfo([TDMessage objectWithJSON:@{}]),
			"a message with no content key at all must report no media info, not crash");

	return outcome;
}

TGTestOutcome TGFlattenMessageContentTestFlattenEntitiesMapsVariousKindsAndSkipsMalformed(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *raw = @[
		TDFixtureJSON(@"textEntity", @{ @"offset" : @0, @"length" : @4,
			@"type" : TDFixtureJSON(@"textEntityTypeBold", @{})}),
		TDFixtureJSON(@"textEntity", @{ @"offset" : @5, @"length" : @3,
			@"type" : TDFixtureJSON(@"textEntityTypeTextUrl", @{ @"url" : @"https://example.com"})}),
		TDFixtureJSON(@"textEntity", @{ @"offset" : @9, @"length" : @6,
			@"type" : TDFixtureJSON(@"textEntityTypeMentionName", @{ @"user_id" : @12345})}),
		TDFixtureJSON(@"textEntity", @{ @"offset" : @16, @"length" : @10,
			@"type" : TDFixtureJSON(@"textEntityTypePreCode", @{ @"language" : @"swift"})}),
		TDFixtureJSON(@"textEntity", @{ @"offset" : @26, @"length" : @2,
			@"type" : TDFixtureJSON(@"textEntityTypeCustomEmoji", @{ @"custom_emoji_id" : @"5368324170671202286"})}),
		TDFixtureJSON(@"textEntity", @{ @"offset" : @30, @"length" : @2}),
		@"not a dictionary entity",
	];

	NSArray<TDTextEntity *> *typed = TGTypedEntitiesFromWire(raw);

	TGTestExpectEqualInteger(&outcome, (NSInteger)typed.count, 5,
			"an entity missing its type and a non-dictionary entry must both be dropped, leaving only the 5 well-formed entities");

	TDTextEntity *bold = typed[0];
	TGTestExpectTrue(&outcome, bold.type.kind == TDTextEntityTypeKindTextEntityTypeBold,
			"textEntityTypeBold must come back as a bold type");
	TGTestExpectEqualInteger(&outcome, bold.offset, 0,
			"the bold entity's offset must round-trip verbatim");
	TGTestExpectEqualInteger(&outcome, bold.length, 4,
			"the bold entity's length must round-trip verbatim");

	TDTextEntity *textUrl = typed[1];
	TGTestExpectTrue(&outcome, textUrl.type.kind == TDTextEntityTypeKindTextEntityTypeTextUrl,
			"textEntityTypeTextUrl must come back as a text-url type");
	TGTestExpectTrue(&outcome,
			[((TDTextEntityTypeTextUrl *)textUrl.type).url isEqualToString:@"https://example.com"],
			"the text-url entity's url must round-trip verbatim");

	TDTextEntity *mention = typed[2];
	TGTestExpectTrue(&outcome, mention.type.kind == TDTextEntityTypeKindTextEntityTypeMentionName,
			"textEntityTypeMentionName must come back as a mention-name type");
	TGTestExpectEqualInteger(&outcome, ((TDTextEntityTypeMentionName *)mention.type).userId, 12345,
			"the mention entity's userId must round-trip from type.user_id");

	TDTextEntity *preCode = typed[3];
	TGTestExpectTrue(&outcome, [((TDTextEntityTypePreCode *)preCode.type).language isEqualToString:@"swift"],
			"the pre-code entity's language must round-trip from type.language");

	TDTextEntity *customEmoji = typed[4];
	TGTestExpectTrue(&outcome,
			((TDTextEntityTypeCustomEmoji *)customEmoji.type).customEmojiId == 5368324170671202286LL,
			"the custom-emoji id is serialized by TDLib as a JSON string and must be read back as its exact int64 value, not truncated or defaulted to zero");

	return outcome;
}

TGTestOutcome TGFlattenMessageContentTestSelfDestructImmediateSentinel(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *destruct = [TGMCSelfDestruct(kSelfDestructViewOnce) jsonRepresentation];

	TGTestExpectTrue(&outcome, [destruct[@"@type"] isEqualToString:@"messageSelfDestructTypeImmediately"],
			"the view-once sentinel must produce the immediately-typed self-destruct dict, not a timer");
	TGTestExpectTrue(&outcome, destruct[@"self_destruct_time"] == nil,
			"the immediately-typed self-destruct dict must not carry a self_destruct_time key");

	return outcome;
}

TGTestOutcome TGFlattenMessageContentTestSelfDestructZeroAndNegativeReturnNil(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGMCSelfDestruct(0) == nil,
			"zero seconds must produce nil, meaning no self-destruct at all");
	TGTestExpectTrue(&outcome, TGMCSelfDestruct(-2) == nil,
			"a negative value other than the view-once sentinel must also produce nil, not a timer with a negative time");

	return outcome;
}

TGTestOutcome TGFlattenMessageContentTestSelfDestructPositiveSecondsReturnsTimer(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *oneSecond = [TGMCSelfDestruct(1) jsonRepresentation];
	NSDictionary *anHour = [TGMCSelfDestruct(3600) jsonRepresentation];

	TGTestExpectTrue(&outcome, [oneSecond[@"@type"] isEqualToString:@"messageSelfDestructTypeTimer"],
			"the smallest positive value, 1 second, must already cross into the timer type");
	TGTestExpectEqualInteger(&outcome, [oneSecond[@"self_destruct_time"] integerValue], 1,
			"the timer dict's self_destruct_time must round-trip the requested seconds verbatim");
	TGTestExpectTrue(&outcome, [anHour[@"@type"] isEqualToString:@"messageSelfDestructTypeTimer"],
			"a larger positive value must also produce the timer type");
	TGTestExpectEqualInteger(&outcome, [anHour[@"self_destruct_time"] integerValue], 3600,
			"the timer dict's self_destruct_time must round-trip a larger value verbatim");

	return outcome;
}
