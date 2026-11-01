#import "tg_direct_messages_tests.h"
#import "TDFixtures.h"
#import "TDDirectMessagesChatTopic.h"
#import "TDMessage.h"
#import "TDMessageSenderUser.h"
#import "../../src/TDLibClient/TGDirectMessagesDerivation.h"
#import <Foundation/Foundation.h>

static TDMessage *TGDirectMessagesTestMessage(NSDictionary *content) {
	return [TDMessage objectWithJSON:TDFixtureJSON(@"message", @{ @"content" : content})];
}

static TDMessage *TGDirectMessagesTestMessageOfType(NSString *type) {
	return TGDirectMessagesTestMessage(@{@"@type" : type});
}

TGTestOutcome TGDirectMessagesTestPreviewForPhoto(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGDirectMessagesPreviewText(TGDirectMessagesTestMessageOfType(@"messagePhoto")) isEqualToString:@"Photo"],
		"messagePhoto with no text or caption must preview as \"Photo\"");

	return outcome;
}

TGTestOutcome TGDirectMessagesTestPreviewForVideo(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGDirectMessagesPreviewText(TGDirectMessagesTestMessageOfType(@"messageVideo")) isEqualToString:@"Video"],
		"messageVideo with no text or caption must preview as \"Video\"");

	return outcome;
}

TGTestOutcome TGDirectMessagesTestPreviewForVideoNote(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGDirectMessagesPreviewText(TGDirectMessagesTestMessageOfType(@"messageVideoNote"))
			isEqualToString:@"Video Message"],
		"messageVideoNote must preview as \"Video Message\"");

	return outcome;
}

TGTestOutcome TGDirectMessagesTestPreviewForVoiceNote(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGDirectMessagesPreviewText(TGDirectMessagesTestMessageOfType(@"messageVoiceNote"))
			isEqualToString:@"Voice message"],
		"messageVoiceNote must preview as \"Voice message\"");

	return outcome;
}

TGTestOutcome TGDirectMessagesTestPreviewForSticker(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGDirectMessagesPreviewText(TGDirectMessagesTestMessageOfType(@"messageSticker")) isEqualToString:@"Sticker"],
		"messageSticker must preview as \"Sticker\"");

	return outcome;
}

TGTestOutcome TGDirectMessagesTestPreviewForDocument(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGDirectMessagesPreviewText(TGDirectMessagesTestMessageOfType(@"messageDocument")) isEqualToString:@"File"],
		"a document without a file name must preview as \"File\"");

	return outcome;
}

TGTestOutcome TGDirectMessagesTestPreviewForDocumentUsesFileName(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDMessage *message = TGDirectMessagesTestMessage(TDFixtureJSON(@"messageDocument", @{
		@"document" : TDFixtureJSON(@"document", @{ @"file_name" : @"Legacy Archive.zip"}),
	}));

	TGTestExpectTrue(&outcome, [TGDirectMessagesPreviewText(message) isEqualToString:@"Legacy Archive.zip"],
		"a document with a file name must preview as that file name");

	return outcome;
}

TGTestOutcome TGDirectMessagesTestPreviewPrefersTextOverKind(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDMessage *message = TGDirectMessagesTestMessage(TDFixtureJSON(@"messageText", @{
		@"text" : TDFixtureJSON(@"formattedText", @{ @"text" : @"hello"}),
	}));

	TGTestExpectTrue(&outcome, [TGDirectMessagesPreviewText(message) isEqualToString:@"hello"],
		"a non-empty text must take priority over the content kind's fixed label");

	return outcome;
}

TGTestOutcome TGDirectMessagesTestPreviewFallsBackToCaptionWhenNoText(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDMessage *message = TGDirectMessagesTestMessage(TDFixtureJSON(@"messagePhoto", @{
		@"caption" : TDFixtureJSON(@"formattedText", @{ @"text" : @"a caption"}),
	}));

	TGTestExpectTrue(&outcome, [TGDirectMessagesPreviewText(message) isEqualToString:@"a caption"],
		"with no text, a non-empty caption must take priority over the content kind's fixed label");

	return outcome;
}

TGTestOutcome TGDirectMessagesTestPreviewForAudio(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGDirectMessagesPreviewText(TGDirectMessagesTestMessageOfType(@"messageAudio")) isEqualToString:@"Audio"],
		"an audio file with no name must preview as Audio, the same noun the forum-topic preview builder uses");

	return outcome;
}

TGTestOutcome TGDirectMessagesTestPreviewForAudioUsesTitleAndPerformer(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDMessage *message = TGDirectMessagesTestMessage(TDFixtureJSON(@"messageAudio", @{
		@"audio" : TDFixtureJSON(@"audio", @{ @"title" : @"Blue in Green", @"performer" : @"Miles Davis"}),
	}));

	TGTestExpectTrue(&outcome, [TGDirectMessagesPreviewText(message) isEqualToString:@"Blue in Green — Miles Davis"],
		"an audio file with a title and a performer must preview as both, joined");

	return outcome;
}

TGTestOutcome TGDirectMessagesTestPreviewForAnimation(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGDirectMessagesPreviewText(TGDirectMessagesTestMessageOfType(@"messageAnimation")) isEqualToString:@"GIF"],
		"a GIF must preview as GIF rather than leaving the topic row's preview line blank");

	return outcome;
}

TGTestOutcome TGDirectMessagesTestPreviewForLocation(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGDirectMessagesPreviewText(TGDirectMessagesTestMessageOfType(@"messageLocation")) isEqualToString:@"Location"],
		"a shared location must preview as Location");

	return outcome;
}

TGTestOutcome TGDirectMessagesTestPreviewForContact(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGDirectMessagesPreviewText(TGDirectMessagesTestMessageOfType(@"messageContact")) isEqualToString:@"Contact"],
		"a shared contact must preview as Contact");

	return outcome;
}

TGTestOutcome TGDirectMessagesTestPreviewForPoll(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGDirectMessagesPreviewText(TGDirectMessagesTestMessageOfType(@"messagePoll")) isEqualToString:@"Poll"],
		"a poll must preview as Poll");

	return outcome;
}

TGTestOutcome TGDirectMessagesTestPreviewFallsBackForUnknownKind(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGDirectMessagesPreviewText(TGDirectMessagesTestMessageOfType(@"messagePinMessage")) isEqualToString:@""],
		"a content kind with no case in this mapper must preview as empty, not crash");

	return outcome;
}

TGTestOutcome TGDirectMessagesTestPreviewFallsBackForNilMessage(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGDirectMessagesPreviewText(nil) isEqualToString:@""],
		"a nil message must preview as empty, not crash");

	return outcome;
}

TGTestOutcome TGDirectMessagesTestTopicDecodesRealisticPayload(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDDirectMessagesChatTopic *topic = [TDDirectMessagesChatTopic objectWithJSON:TDFixtureJSON(@"directMessagesChatTopic", @{
		@"id" : @9,
		@"chat_id" : @1002,
		@"sender_id" : TDFixtureJSON(@"messageSenderUser", @{ @"user_id" : @55}),
		@"order" : @123456,
		@"can_send_unpaid_messages" : @YES,
		@"is_marked_as_unread" : @YES,
		@"unread_count" : @4,
		@"unread_reaction_count" : @2,
		@"last_message" : TDFixtureJSON(@"message", @{
			@"content" : TDFixtureJSON(@"messageSticker", @{}),
			@"date" : @5000,
			@"is_outgoing" : @YES,
		}),
	})];

	TGTestExpectTrue(&outcome, topic != nil, "a well-formed direct-messages topic must decode, not return nil");
	TGTestExpectEqualLongLong(&outcome, topic.identifier, 9, "identifier must round-trip from topic.id");
	TGTestExpectEqualLongLong(&outcome, topic.chatId, 1002, "chatId must round-trip from topic.chat_id");
	TGTestExpectTrue(&outcome, [topic.senderId isKindOfClass:TDMessageSenderUser.class] && ((TDMessageSenderUser *)topic.senderId).userId == 55,
		"the sender must decode as the user from sender_id");
	TGTestExpectEqualLongLong(&outcome, topic.order, 123456, "order must round-trip from topic.order");
	TGTestExpectTrue(&outcome, topic.canSendUnpaidMessages,
		"canSendUnpaidMessages must round-trip from topic.can_send_unpaid_messages");
	TGTestExpectTrue(&outcome, topic.isMarkedAsUnread,
		"isMarkedAsUnread must round-trip from topic.is_marked_as_unread");
	TGTestExpectEqualLongLong(&outcome, topic.unreadCount, 4, "unreadCount must round-trip from topic.unread_count");
	TGTestExpectEqualLongLong(&outcome, topic.unreadReactionCount, 2,
		"unreadReactionCount must round-trip from topic.unread_reaction_count");
	TGTestExpectTrue(&outcome, [TGDirectMessagesPreviewText(topic.lastMessage) isEqualToString:@"Sticker"],
		"the preview must be the preview of last_message");
	TGTestExpectEqualInteger(&outcome, topic.lastMessage.date, 5000, "the date must come from last_message.date");
	TGTestExpectTrue(&outcome, topic.lastMessage.isOutgoing,
		"outgoing must come from last_message.is_outgoing");

	return outcome;
}
