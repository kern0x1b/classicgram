#import "tg_flatten_message_content_tests.h"
#import "../../src/Wire/Flatten/TGFlattenMessageContent.h"
#import "TDLib.h"
#import <Foundation/Foundation.h>

TGTestOutcome TGFlattenMessageContentTestHasMediaInfoForMediaKinds(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray<NSString *> *mediaKinds = @[
		@"messagePhoto", @"messageVideo", @"messageAnimation", @"messageDocument", @"messageAudio",
		@"messageVoiceNote", @"messageVideoNote", @"messageSticker", @"messageAnimatedEmoji",
	];
	for (NSString *kind in mediaKinds) {
		NSDictionary *message = @{@"content" : @{@"@type" : kind}};
		TGTestExpectTrue(&outcome, TGMCHasMediaInfo(message),
				"every media content kind must report media info, so the caption action is offered");
	}

	return outcome;
}

TGTestOutcome TGFlattenMessageContentTestHasNoMediaInfoForOtherContent(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *text = @{@"content" : @{@"@type" : @"messageText", @"text" : @{@"text" : @"hi"}}};
	TGTestExpectTrue(&outcome, !TGMCHasMediaInfo(text),
			"a content kind with no media mapping, such as messageText, must report no media info");
	TGTestExpectTrue(&outcome, !TGMCHasMediaInfo(@{@"content" : @{}}),
			"an empty content dictionary must report no media info, not crash");
	TGTestExpectTrue(&outcome, !TGMCHasMediaInfo(nil),
			"a nil message must report no media info, not crash");
	TGTestExpectTrue(&outcome, !TGMCHasMediaInfo(@{}),
			"a message with no content key at all must report no media info, not crash");

	return outcome;
}

TGTestOutcome TGFlattenMessageContentTestFlattenEntitiesMapsVariousKindsAndSkipsMalformed(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *raw = @[
		@{@"offset" : @0, @"length" : @4,
			@"type" : @{@"@type" : @"textEntityTypeBold"}},
		@{@"offset" : @5, @"length" : @3,
			@"type" : @{@"@type" : @"textEntityTypeTextUrl", @"url" : @"https://example.com"}},
		@{@"offset" : @9, @"length" : @6,
			@"type" : @{@"@type" : @"textEntityTypeMentionName", @"user_id" : @12345}},
		@{@"offset" : @16, @"length" : @10,
			@"type" : @{@"@type" : @"textEntityTypePreCode", @"language" : @"swift"}},
		@{@"offset" : @26, @"length" : @2,
			@"type" : @{@"@type" : @"textEntityTypeCustomEmoji", @"custom_emoji_id" : @"5368324170671202286"}},
		@{@"offset" : @30, @"length" : @2},
		@"not a dictionary entity",
	];

	NSArray *flat = TGMCFlattenEntities(raw);

	TGTestExpectEqualInteger(&outcome, (NSInteger)flat.count, 5,
			"an entity missing its type and a non-dictionary entry must both be dropped, leaving only the 5 well-formed entities");

	NSDictionary *bold = flat[0];
	TGTestExpectTrue(&outcome, [bold[@"kind"] isEqualToString:@"Bold"],
			"textEntityTypeBold must flatten to kind Bold with the textEntityType prefix stripped");
	TGTestExpectEqualInteger(&outcome, [bold[@"offset"] integerValue], 0,
			"the bold entity's offset must round-trip verbatim");
	TGTestExpectEqualInteger(&outcome, [bold[@"length"] integerValue], 4,
			"the bold entity's length must round-trip verbatim");
	TGTestExpectTrue(&outcome, [bold[@"url"] isEqualToString:@""],
			"the bold entity has no url, so it must default to an empty string, not nil or a crash");

	NSDictionary *textUrl = flat[1];
	TGTestExpectTrue(&outcome, [textUrl[@"kind"] isEqualToString:@"TextUrl"],
			"textEntityTypeTextUrl must flatten to kind TextUrl");
	TGTestExpectTrue(&outcome, [textUrl[@"url"] isEqualToString:@"https://example.com"],
			"the text-url entity's url must round-trip verbatim");

	NSDictionary *mention = flat[2];
	TGTestExpectTrue(&outcome, [mention[@"kind"] isEqualToString:@"MentionName"],
			"textEntityTypeMentionName must flatten to kind MentionName");
	TGTestExpectEqualInteger(&outcome, [mention[@"userId"] integerValue], 12345,
			"the mention entity's userId must round-trip from type.user_id");

	NSDictionary *preCode = flat[3];
	TGTestExpectTrue(&outcome, [preCode[@"kind"] isEqualToString:@"PreCode"],
			"textEntityTypePreCode must flatten to kind PreCode");
	TGTestExpectTrue(&outcome, [preCode[@"language"] isEqualToString:@"swift"],
			"the pre-code entity's language must round-trip from type.language");

	NSDictionary *customEmoji = flat[4];
	TGTestExpectTrue(&outcome, [customEmoji[@"kind"] isEqualToString:@"CustomEmoji"],
			"textEntityTypeCustomEmoji must flatten to kind CustomEmoji");
	TGTestExpectTrue(&outcome,
			[customEmoji[@"customEmojiId"] isKindOfClass:NSNumber.class] &&
				[customEmoji[@"customEmojiId"] longLongValue] == 5368324170671202286LL,
			"the custom-emoji id is serialized by TDLib as a JSON string and must be read back as its exact int64 value, not truncated or defaulted to zero");

	return outcome;
}

TGTestOutcome TGFlattenMessageContentTestEntityKindStripsPrefixAndPassesThroughOthers(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGMCEntityKind(@"textEntityTypeBold") isEqualToString:@"Bold"],
			"a name with the textEntityType prefix must have exactly that prefix stripped");
	TGTestExpectTrue(&outcome, [TGMCEntityKind(@"textEntityTypeItalic") isEqualToString:@"Italic"],
			"stripping must work for any suffix, not just one hardcoded kind");
	TGTestExpectTrue(&outcome, [TGMCEntityKind(@"customKind") isEqualToString:@"customKind"],
			"a name without the textEntityType prefix must pass through unchanged");
	TGTestExpectTrue(&outcome, [TGMCEntityKind(@"") isEqualToString:@""],
			"an empty name must pass through as an empty string");

	return outcome;
}

TGTestOutcome TGFlattenMessageContentTestEntityKindFallsBackForNil(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGMCEntityKind(nil) isEqualToString:@""],
			"a nil type name must flatten to an empty string, not crash");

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
