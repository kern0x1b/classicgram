#import "tg_flatten_bots_tests.h"
#import "../../src/Wire/Flatten/TGFlattenBots.h"
#import <Foundation/Foundation.h>

TGTestOutcome TGFlattenBotsTestMarkupComposesFromRealisticPayload(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *inlineMarkup = @{
		@"@type" : @"replyMarkupInlineKeyboard",
		@"rows" : @[
			@[@{@"text" : @"Open", @"type" : @{@"@type" : @"inlineKeyboardButtonTypeUrl", @"url" : @"https://example.com"}}],
		],
	};
	NSDictionary *messageWithSnakeCaseKey = @{
		@"@type" : @"message",
		@"reply_markup" : inlineMarkup,
	};
	NSDictionary *messageWithCamelCaseKey = @{
		@"@type" : @"message",
		@"replyMarkup" : inlineMarkup,
	};

	TGTestExpectTrue(&outcome, [TGBMarkup(messageWithSnakeCaseKey) isEqual:inlineMarkup],
			"a message with a snake_case reply_markup key must resolve to that markup dictionary");
	TGTestExpectTrue(&outcome, [TGBMarkup(messageWithCamelCaseKey) isEqual:inlineMarkup],
			"a message with only the camelCase replyMarkup key must fall back to it");

	return outcome;
}

TGTestOutcome TGFlattenBotsTestMarkupReturnsNilForNonDictionaryOrMissingKeys(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGBMarkup(nil) == nil,
			"a nil message must resolve to nil markup, not crash");
	TGTestExpectTrue(&outcome, TGBMarkup((NSDictionary *)@"not a dictionary") == nil,
			"a non-dictionary message must resolve to nil markup, not crash");
	TGTestExpectTrue(&outcome, TGBMarkup(@{@"@type" : @"message"}) == nil,
			"a message with neither reply_markup nor replyMarkup must resolve to nil markup");

	return outcome;
}
