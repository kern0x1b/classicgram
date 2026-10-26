#import "TGFlattenDirectMessages.h"
#import "TGFlattenMessage.h"
#import "TGDisappearingMedia.h"
#import "TGTDLibInt64.h"
#import "TGMediaPreviewName.h"
#import "TGLocalization.h"
#import "TDMessageContent.h"
#import "TDMessageSender.h"
#import "TGFlattenValues.h"

static NSDictionary *TGDMDict(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

static NSString *TGDMString(id value) {
	return [value isKindOfClass:NSString.class] ? value : @"";
}

static NSNumber *TGDMNumber(id value) {
	return [value isKindOfClass:NSNumber.class] ? value : [NSNumber numberWithInt:0];
}

static int64_t TGDMInt64(id value) {
	return TGTDLibInt64(value);
}

static NSNumber *TGDMInt64Number(id value) {
	if ([value isKindOfClass:NSNumber.class])
		return value;
	if ([value isKindOfClass:NSString.class])
		return [NSNumber numberWithLongLong:TGFlattenLongLong((NSString *)value)];
	return [NSNumber numberWithLongLong:0];
}

NSString *TGDMPreview(NSDictionary *message) {
	NSDictionary *content = TGDMDict(TGFlattenDictOf(message)[@"content"]);
	NSString *type = TGDMString(TGFlattenDictOf(content)[@"@type"]);
	if (TGMessageDisappears(message)) {
		NSString *disappearing = TGDisappearingMediaLabel(type);
		if (disappearing)
			return disappearing;
	}
	NSDictionary *text = TGDMDict(TGFlattenDictOf(content)[@"text"]);
	if (text && [TGFlattenDictOf(text)[@"text"] isKindOfClass:NSString.class] && [TGFlattenDictOf(text)[@"text"] length])
		return TGFlattenDictOf(text)[@"text"];
	NSDictionary *caption = TGDMDict(TGFlattenDictOf(content)[@"caption"]);
	if (caption && [TGFlattenDictOf(caption)[@"text"] isKindOfClass:NSString.class] && [TGFlattenDictOf(caption)[@"text"] length])
		return TGFlattenDictOf(caption)[@"text"];
	TDMessageContentKind contentKind = TDMessageContentKindForTypeName(type);
	switch (contentKind) {
		case TDMessageContentKindMessagePhoto:
			return TGL(@"Message.Photo", @"Photo");
		case TDMessageContentKindMessageVideo:
			return TGL(@"Message.Video", @"Video");
		case TDMessageContentKindMessageVideoNote:
			return TGL(@"Message.VideoMessage", @"Video Message");
		case TDMessageContentKindMessageVoiceNote:
			return TGL(@"Message.Audio", @"Voice message");
		case TDMessageContentKindMessageSticker:
			return TGL(@"Message.Sticker", @"Sticker");
		case TDMessageContentKindMessageDocument:
			return TGMediaPreviewName(content) ?: TGL(@"Message.File", @"File");
		case TDMessageContentKindMessageAudio:
			return TGMediaPreviewName(content) ?: TGL(@"SharedMedia.CategoryOther", @"Audio");
		case TDMessageContentKindMessageAnimation:
			return TGL(@"Message.Animation", @"GIF");
		case TDMessageContentKindMessageLocation:
			return TGL(@"Message.Location", @"Location");
		case TDMessageContentKindMessageContact:
			return TGL(@"Message.Contact", @"Contact");
		case TDMessageContentKindMessagePoll:
			return TGL(@"Watch.Message.Poll", @"Poll");
		default:
			break;
	}
	return TGMessageContentKindLabel(content) ?: @"";
}

NSDictionary *TGDMFlattenTopic(NSDictionary *topic) {
	if (![topic isKindOfClass:NSDictionary.class])
		return nil;
	NSDictionary *sender = TGDMDict(TGFlattenDictOf(topic)[@"sender_id"]);
	BOOL senderIsChat = TDMessageSenderKindForTypeName(TGDMString(TGFlattenDictOf(sender)[@"@type"])) == TDMessageSenderKindMessageSenderChat;
	int64_t senderUserId = senderIsChat ? 0 : TGDMInt64(TGFlattenDictOf(sender)[@"user_id"]);
	int64_t senderChatId = senderIsChat ? TGDMInt64(TGFlattenDictOf(sender)[@"chat_id"]) : 0;
	NSDictionary *last = TGDMDict(TGFlattenDictOf(topic)[@"last_message"]);
	NSDictionary *draft = TGDMDict(TGFlattenDictOf(topic)[@"draft_message"]);

	return @{
		@"topicId" : TGDMNumber(TGFlattenDictOf(topic)[@"id"]),
		@"chatId" : TGDMNumber(TGFlattenDictOf(topic)[@"chat_id"]),
		@"senderUserId" : @(senderUserId),
		@"senderChatId" : @(senderChatId),
		@"order" : TGDMInt64Number(TGFlattenDictOf(topic)[@"order"]),
		@"canSendUnpaidMessages" : @(TGFlattenBool(TGDMNumber(TGFlattenDictOf(topic)[@"can_send_unpaid_messages"]))),
		@"isMarkedAsUnread" : @(TGFlattenBool(TGDMNumber(TGFlattenDictOf(topic)[@"is_marked_as_unread"]))),
		@"unread" : TGDMNumber(TGFlattenDictOf(topic)[@"unread_count"]),
		@"lastReadInboxMessageId" : TGDMInt64Number(TGFlattenDictOf(topic)[@"last_read_inbox_message_id"]),
		@"lastReadOutboxMessageId" : TGDMInt64Number(TGFlattenDictOf(topic)[@"last_read_outbox_message_id"]),
		@"unreadReactions" : TGDMNumber(TGFlattenDictOf(topic)[@"unread_reaction_count"]),
		@"text" : TGDMPreview(last) ?: @"",
		@"date" : TGDMNumber(TGFlattenDictOf(last)[@"date"]),
		@"outgoing" : @(TGFlattenBool(TGDMNumber(TGFlattenDictOf(last)[@"is_outgoing"]))),
		@"draftMessage" : draft ?: (id)[NSNull null],
	};
}
