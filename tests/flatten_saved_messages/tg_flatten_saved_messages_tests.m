#import "tg_flatten_saved_messages_tests.h"
#import "../../src/Wire/Flatten/TGFlattenSavedMessages.h"
#import "TDMessage.h"
#import <Foundation/Foundation.h>

static TDMessage *TGFlattenSavedMessagesMessageWithContent(NSDictionary *content) {
	return [TDMessage objectWithJSON:@{@"@type" : @"message",
		@"id" : @1,
		@"content" : content}];
}

static TDMessage *TGFlattenSavedMessagesMessageOfType(NSString *type) {
	return TGFlattenSavedMessagesMessageWithContent(@{@"@type" : type});
}

TGTestOutcome TGFlattenSavedMessagesTestPreviewForPhoto(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGSavedPreview(TGFlattenSavedMessagesMessageOfType(@"messagePhoto")) isEqualToString:@"Photo"],
			"messagePhoto with no caption must preview as \"Photo\"");

	return outcome;
}

TGTestOutcome TGFlattenSavedMessagesTestPreviewForVideo(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGSavedPreview(TGFlattenSavedMessagesMessageOfType(@"messageVideo")) isEqualToString:@"Video"],
			"messageVideo with no caption must preview as \"Video\"");

	return outcome;
}

TGTestOutcome TGFlattenSavedMessagesTestPreviewForVideoNote(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGSavedPreview(TGFlattenSavedMessagesMessageOfType(@"messageVideoNote"))
					isEqualToString:@"Video Message"],
			"messageVideoNote must preview as \"Video Message\"");

	return outcome;
}

TGTestOutcome TGFlattenSavedMessagesTestPreviewForVoiceNote(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGSavedPreview(TGFlattenSavedMessagesMessageOfType(@"messageVoiceNote"))
					isEqualToString:@"Voice message"],
			"messageVoiceNote must preview as \"Voice message\"");

	return outcome;
}

TGTestOutcome TGFlattenSavedMessagesTestPreviewForAudio(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGSavedPreview(TGFlattenSavedMessagesMessageOfType(@"messageAudio")) isEqualToString:@"Audio"],
			"messageAudio must preview as \"Audio\"");

	return outcome;
}

TGTestOutcome TGFlattenSavedMessagesTestPreviewForDocument(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGSavedPreview(TGFlattenSavedMessagesMessageOfType(@"messageDocument"))
					isEqualToString:@"File"],
			"messageDocument must preview as \"File\"");

	return outcome;
}

TGTestOutcome TGFlattenSavedMessagesTestPreviewForSticker(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGSavedPreview(TGFlattenSavedMessagesMessageOfType(@"messageSticker"))
					isEqualToString:@"Sticker"],
			"messageSticker must preview as \"Sticker\"");

	return outcome;
}

TGTestOutcome TGFlattenSavedMessagesTestPreviewForAnimation(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGSavedPreview(TGFlattenSavedMessagesMessageOfType(@"messageAnimation")) isEqualToString:@"GIF"],
			"messageAnimation must preview as \"GIF\"");

	return outcome;
}

TGTestOutcome TGFlattenSavedMessagesTestPreviewForLocation(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGSavedPreview(TGFlattenSavedMessagesMessageOfType(@"messageLocation"))
					isEqualToString:@"Location"],
			"messageLocation must preview as \"Location\"");

	return outcome;
}

TGTestOutcome TGFlattenSavedMessagesTestPreviewForVenue(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGSavedPreview(TGFlattenSavedMessagesMessageOfType(@"messageVenue")) isEqualToString:@"Location"],
			"messageVenue must preview as \"Location\", the same as messageLocation");

	return outcome;
}

TGTestOutcome TGFlattenSavedMessagesTestPreviewForContact(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGSavedPreview(TGFlattenSavedMessagesMessageOfType(@"messageContact"))
					isEqualToString:@"Contact"],
			"messageContact must preview as \"Contact\"");

	return outcome;
}

TGTestOutcome TGFlattenSavedMessagesTestPreviewForPoll(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGSavedPreview(TGFlattenSavedMessagesMessageOfType(@"messagePoll")) isEqualToString:@"Poll"],
			"messagePoll must preview as \"Poll\"");

	return outcome;
}

TGTestOutcome TGFlattenSavedMessagesTestPreviewFallsBackForUnknownKind(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGSavedPreview(TGFlattenSavedMessagesMessageOfType(@"messageSomeFutureKind"))
					isEqualToString:@""],
			"an unrecognised content kind must preview as empty, not crash or fabricate text");

	return outcome;
}

TGTestOutcome TGFlattenSavedMessagesTestTopicRowsNameEveryKind(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDMessage *call = TGFlattenSavedMessagesMessageWithContent(@{@"@type" : @"messageCall",
		@"is_video" : @NO,
		@"discard_reason" : @{@"@type" : @"callDiscardReasonHungUp"}});
	TGTestExpectTrue(&outcome, [TGSavedPreview(call) isEqualToString:@"Incoming Call"],
			"a saved call names itself, where the topic row used to be blank");

	TDMessage *expired = TGFlattenSavedMessagesMessageWithContent(@{@"@type" : @"messageExpiredPhoto"});
	TGTestExpectTrue(&outcome,
			[TGSavedPreview(expired) isEqualToString:@"Photo has expired"],
			"an expired photo says so");

	TDMessage *secret = TGFlattenSavedMessagesMessageWithContent(@{@"@type" : @"messagePhoto",
		@"is_secret" : @YES,
		@"caption" : @{@"@type" : @"formattedText", @"text" : @"the words meant to be seen once"}});
	TGTestExpectTrue(&outcome,
			[TGSavedPreview(secret) isEqualToString:@"Disappearing Photo"],
			"a disappearing photo names itself rather than lending its caption to the row");

	TDMessage *unknown = TGFlattenSavedMessagesMessageWithContent(@{@"@type" : @"messageSomethingTelegramAddedLater"});
	TGTestExpectTrue(&outcome, [TGSavedPreview(unknown) isEqualToString:@""],
			"a kind this build has never heard of leaves the row empty rather than inventing "
			"a name");

	return outcome;
}
