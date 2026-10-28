#import "tg_flatten_reactions_tests.h"
#import "../../src/Wire/Flatten/TGFlattenReactions.h"
#import <Foundation/Foundation.h>

TGTestOutcome TGFlattenReactionsTestChatIsSavedMessagesTrueWhenChatIdMatches(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGChatIsSavedMessages(777, 777) == YES,
			"a chat whose id equals the account's own Saved Messages chat id must be recognised as Saved Messages, "
			"so a renamed tag's label can be shown on its bubble only there");

	return outcome;
}

TGTestOutcome TGFlattenReactionsTestChatIsSavedMessagesFalseWhenChatIdDiffers(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGChatIsSavedMessages(777, 888) == NO,
			"an ordinary chat must never be treated as Saved Messages just because both ids are non-zero, "
			"otherwise a plain reaction in a normal chat would grow a tag label");

	return outcome;
}

TGTestOutcome TGFlattenReactionsTestChatIsSavedMessagesFalseWhenEitherIdIsZero(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGChatIsSavedMessages(0, 0) == NO,
			"two zero chat ids must not be reported as a Saved Messages match, since 0 means unknown, not equal");
	TGTestExpectTrue(&outcome, TGChatIsSavedMessages(777, 0) == NO,
			"a zero Saved Messages chat id (not yet known) must never match any real chat");
	TGTestExpectTrue(&outcome, TGChatIsSavedMessages(0, 777) == NO,
			"a zero chat id (not yet known) must never match a real Saved Messages chat");

	return outcome;
}

TGTestOutcome TGFlattenReactionsTestSavedMessagesTagLookupKeyPrefersEmoji(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *key = TGSavedMessagesTagLookupKey(@"\U0001F44D", 555);

	TGTestExpectTrue(&outcome, [key isEqualToString:@"\U0001F44D"],
			"an emoji tag must be keyed by its own emoji even when a custom emoji id is also present, "
			"matching the key scheme the Tags screen already uses");

	return outcome;
}

TGTestOutcome TGFlattenReactionsTestSavedMessagesTagLookupKeyBuildsCustomKeyWhenNoEmoji(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *key = TGSavedMessagesTagLookupKey(nil, 555);

	TGTestExpectTrue(&outcome, [key isEqualToString:@"custom:555"],
			"a custom emoji tag with no plain emoji must be keyed as custom:<id>, "
			"matching the key scheme the Tags screen already uses");

	return outcome;
}

TGTestOutcome TGFlattenReactionsTestSavedMessagesTagLookupKeyReturnsNilWhenNeitherIsSet(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGSavedMessagesTagLookupKey(nil, 0) == nil,
			"a tag with neither an emoji nor a custom emoji id must have no lookup key, not crash or fabricate one");
	TGTestExpectTrue(&outcome, TGSavedMessagesTagLookupKey(@"", 0) == nil,
			"an empty emoji string must be treated the same as no emoji at all");

	return outcome;
}
