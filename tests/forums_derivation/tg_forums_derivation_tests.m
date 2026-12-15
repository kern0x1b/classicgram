#import "tg_forums_derivation_tests.h"
#import "TDFixtures.h"
#import "../../src/Wire/Flatten/TGForumsDerivation.h"
#import "TDLib.h"
#import <Foundation/Foundation.h>

static TDMessage *TGForumsDerivationMessageOfContent(NSDictionary *content) {
	return [TDMessage objectWithJSON:TDFixtureJSON(@"message", @{ @"content" : content})];
}

static TDMessage *TGForumsDerivationMessageOfType(NSString *type) {
	return TGForumsDerivationMessageOfContent(@{@"@type" : type});
}

TGTestOutcome TGForumsDerivationTestMessagePreviewForPhoto(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGForumsMessagePreview(TGForumsDerivationMessageOfType(@"messagePhoto"))
			isEqualToString:@"Photo"],
		"messagePhoto with no caption must preview as \"Photo\"");

	return outcome;
}

TGTestOutcome TGForumsDerivationTestMessagePreviewForVideo(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGForumsMessagePreview(TGForumsDerivationMessageOfType(@"messageVideo"))
			isEqualToString:@"Video"],
		"messageVideo with no caption must preview as \"Video\"");

	return outcome;
}

TGTestOutcome TGForumsDerivationTestMessagePreviewForVideoNote(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGForumsMessagePreview(TGForumsDerivationMessageOfType(@"messageVideoNote"))
			isEqualToString:@"Video Message"],
		"messageVideoNote must preview as \"Video Message\"");

	return outcome;
}

TGTestOutcome TGForumsDerivationTestMessagePreviewForVoiceNote(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGForumsMessagePreview(TGForumsDerivationMessageOfType(@"messageVoiceNote"))
			isEqualToString:@"Voice message"],
		"messageVoiceNote must preview as \"Voice message\"");

	return outcome;
}

TGTestOutcome TGForumsDerivationTestMessagePreviewForAudio(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGForumsMessagePreview(TGForumsDerivationMessageOfType(@"messageAudio"))
			isEqualToString:@"Audio"],
		"messageAudio must preview as \"Audio\"");

	return outcome;
}

TGTestOutcome TGForumsDerivationTestMessagePreviewForDocument(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGForumsMessagePreview(TGForumsDerivationMessageOfType(@"messageDocument"))
			isEqualToString:@"File"],
		"messageDocument must preview as \"File\"");

	return outcome;
}

TGTestOutcome TGForumsDerivationTestMessagePreviewForSticker(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGForumsMessagePreview(TGForumsDerivationMessageOfType(@"messageSticker"))
			isEqualToString:@"Sticker"],
		"messageSticker must preview as \"Sticker\"");

	return outcome;
}

TGTestOutcome TGForumsDerivationTestMessagePreviewForAnimation(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGForumsMessagePreview(TGForumsDerivationMessageOfType(@"messageAnimation"))
			isEqualToString:@"GIF"],
		"messageAnimation must preview as \"GIF\"");

	return outcome;
}

TGTestOutcome TGForumsDerivationTestMessagePreviewForLocation(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGForumsMessagePreview(TGForumsDerivationMessageOfType(@"messageLocation"))
			isEqualToString:@"Location"],
		"messageLocation must preview as \"Location\"");

	return outcome;
}

TGTestOutcome TGForumsDerivationTestMessagePreviewForContact(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGForumsMessagePreview(TGForumsDerivationMessageOfType(@"messageContact"))
			isEqualToString:@"Contact"],
		"messageContact must preview as \"Contact\"");

	return outcome;
}

TGTestOutcome TGForumsDerivationTestMessagePreviewForPoll(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGForumsMessagePreview(TGForumsDerivationMessageOfType(@"messagePoll"))
			isEqualToString:@"Poll"],
		"messagePoll must preview as \"Poll\"");

	return outcome;
}

TGTestOutcome TGForumsDerivationTestMessagePreviewForTopicCreated(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGForumsMessagePreview(TGForumsDerivationMessageOfType(@"messageForumTopicCreated"))
			isEqualToString:@"Topic created"],
		"messageForumTopicCreated must preview as \"Topic created\"");

	return outcome;
}

TGTestOutcome TGForumsDerivationTestMessagePreviewForTopicEditedRenamed(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDMessage *message = TGForumsDerivationMessageOfContent(TDFixtureJSON(@"messageForumTopicEdited", @{ @"name" : @"Bugs"}));

	TGTestExpectTrue(&outcome,
		[TGForumsMessagePreview(message) isEqualToString:@"Topic renamed to \"Bugs\""],
		"messageForumTopicEdited with a new name must preview as \"Topic renamed to "
		"\\\"Bugs\\\"\"");

	return outcome;
}

TGTestOutcome TGForumsDerivationTestMessagePreviewForTopicEditedIconOnly(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDMessage *message = TGForumsDerivationMessageOfContent(TDFixtureJSON(@"messageForumTopicEdited", @{
		@"edit_icon_custom_emoji_id" : @YES,
	}));

	TGTestExpectTrue(&outcome,
		[TGForumsMessagePreview(message) isEqualToString:@"Topic icon changed"],
		"messageForumTopicEdited with only an icon change must preview as "
		"\"Topic icon changed\"");

	return outcome;
}

TGTestOutcome TGForumsDerivationTestMessagePreviewForTopicEditedWithNoDetail(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGForumsMessagePreview(TGForumsDerivationMessageOfType(@"messageForumTopicEdited"))
			isEqualToString:@""],
		"messageForumTopicEdited with neither a name nor an icon change must preview as "
		"empty, not fabricate text");

	return outcome;
}

TGTestOutcome TGForumsDerivationTestMessagePreviewFallsBackForUnknownKind(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGForumsMessagePreview(TGForumsDerivationMessageOfType(@"messageSomeFutureKind"))
			isEqualToString:@""],
		"an unrecognised content kind must preview as empty, not crash or fabricate text");

	return outcome;
}

TGTestOutcome TGForumsDerivationTestMessagePreviewForMissingMessage(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGForumsMessagePreview(nil) isEqualToString:@""],
		"a topic without a last message must preview as an empty string");

	return outcome;
}

TGTestOutcome TGForumsDerivationTestTopicRowsNameEveryKind(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGForumsMessagePreview(TGForumsDerivationMessageOfType(@"messageChecklist"))
			isEqualToString:@"Checklist"],
		"a checklist names itself in a topic row, where the row used to be blank");

	TDMessage *groupCall = TGForumsDerivationMessageOfContent(TDFixtureJSON(@"messageGroupCall", @{
		@"was_missed" : @YES}));
	TGTestExpectTrue(&outcome,
		[TGForumsMessagePreview(groupCall) isEqualToString:@"Missed Group Call"],
		"a missed group call names itself in the words the chat uses");

	TDMessage *secret = TGForumsDerivationMessageOfContent(TDFixtureJSON(@"messageVideo", @{
		@"is_secret" : @YES,
		@"caption" : TDFixtureJSON(@"formattedText", @{@"text" : @"the words meant to be seen once"})}));
	TGTestExpectTrue(&outcome,
		[TGForumsMessagePreview(secret) isEqualToString:@"Disappearing Video"],
		"a disappearing video names itself rather than lending its caption to the row");

	return outcome;
}
