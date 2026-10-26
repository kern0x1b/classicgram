#import "TGFlattenSavedMessages.h"
#import "TGFlattenMessage.h"
#import "TGDisappearingMedia.h"
#import "TGLocalization.h"
#import "TDMessageContent.h"
#import "TGMediaPreviewName.h"
#import "TGFlattenValues.h"
#import "TDReactionType.h"
#import "TDSavedMessagesTopicType.h"

NSString *TGSavedPreview(NSDictionary *message) {
	if (![message isKindOfClass:NSDictionary.class])
		return @"";
	NSDictionary *content = TGFlattenDictOf(message)[@"content"];
	if (![content isKindOfClass:NSDictionary.class])
		return @"";
	NSString *type = [TGFlattenDictOf(content)[@"@type"] isKindOfClass:NSString.class] ? TGFlattenDictOf(content)[@"@type"] : @"";
	if (TGMessageDisappears(message)) {
		NSString *disappearing = TGDisappearingMediaLabel(type);
		if (disappearing)
			return disappearing;
	}
	NSDictionary *text = TGFlattenDictOf(content)[@"text"];
	if ([text isKindOfClass:NSDictionary.class]) {
		NSString *body = TGFlattenDictOf(text)[@"text"];
		if ([body isKindOfClass:NSString.class] && TGFlattenLength(body))
			return body;
	}
	NSDictionary *caption = TGFlattenDictOf(content)[@"caption"];
	if ([caption isKindOfClass:NSDictionary.class]) {
		NSString *body = TGFlattenDictOf(caption)[@"text"];
		if ([body isKindOfClass:NSString.class] && TGFlattenLength(body))
			return body;
	}
	if (!TGFlattenLength(type))
		return @"";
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
		case TDMessageContentKindMessageAudio:
			return TGMediaPreviewName(content) ?: TGL(@"SharedMedia.CategoryOther", @"Audio");
		case TDMessageContentKindMessageDocument:
			return TGMediaPreviewName(content) ?: TGL(@"Message.File", @"File");
		case TDMessageContentKindMessageSticker:
			return TGL(@"Message.Sticker", @"Sticker");
		case TDMessageContentKindMessageAnimation:
			return TGL(@"Message.Animation", @"GIF");
		case TDMessageContentKindMessageAnimatedEmoji:
			return TGFlattenDictOf(content)[@"emoji"] ?: TGL(@"Message.Emoji", @"Emoji");
		case TDMessageContentKindMessageLocation:
			return TGL(@"Message.Location", @"Location");
		case TDMessageContentKindMessageLiveLocation:
			return TGL(@"Message.LiveLocation", @"Live location");
		case TDMessageContentKindMessageVenue:
			return TGL(@"Message.Location", @"Location");
		case TDMessageContentKindMessageContact:
			return TGL(@"Message.Contact", @"Contact");
		case TDMessageContentKindMessagePoll:
			return TGL(@"Watch.Message.Poll", @"Poll");
		case TDMessageContentKindMessageDice: {
			NSString *emoji = TGFlattenDictOf(content)[@"emoji"];
			return [emoji isKindOfClass:NSString.class] && TGFlattenLength(emoji)
				? emoji
				: TGL(@"Message.Dice", @"Dice");
		}
		case TDMessageContentKindMessageGame: {
			NSString *gameTitle = TGFlattenDictOf(TGFlattenDictOf(content)[@"game"])[@"title"];
			return [gameTitle isKindOfClass:NSString.class] && TGFlattenLength(gameTitle)
				? gameTitle
				: TGL(@"Message.Game", @"Game");
		}
		case TDMessageContentKindMessageInvoice: {
			id productTitle = TGFlattenDictOf(TGFlattenDictOf(content)[@"product_info"])[@"title"] ?: TGFlattenDictOf(content)[@"title"];
			return [productTitle isKindOfClass:NSString.class] && [productTitle length]
				? productTitle
				: TGL(@"Watch.Message.Invoice", @"Invoice");
		}
		case TDMessageContentKindMessageStory:
			return TGL(@"Message.Story", @"Story");
		case TDMessageContentKindMessagePaidMedia:
			return TGL(@"Message.PaidMedia", @"Paid media");
		case TDMessageContentKindMessageChecklist: {
			NSString *checklistTitle = TGFlattenDictOf(TGFlattenDictOf(TGFlattenDictOf(content)[@"list"])[@"title"])[@"text"];
			return [checklistTitle isKindOfClass:NSString.class] && TGFlattenLength(checklistTitle)
				? checklistTitle
				: TGL(@"Attachment.Todo", @"Checklist");
		}
		case TDMessageContentKindMessageRichMessage:
			return TGL(@"Attachment.Article", @"Article");
		default:
			break;
	}
	return TGMessageContentKindLabel(content) ?: @"";
}

NSNumber *TGSavedTagCustomEmojiId(NSDictionary *tag) {
	if (![tag isKindOfClass:NSDictionary.class])
		return nil;
	if (TDReactionTypeKindForTypeName(TGFlattenDictOf(tag)[@"@type"]) != TDReactionTypeKindReactionTypeCustomEmoji)
		return nil;
	id raw = TGFlattenDictOf(tag)[@"custom_emoji_id"];
	if (![raw isKindOfClass:NSNumber.class] && ![raw isKindOfClass:NSString.class])
		return nil;
	long long value = TGFlattenLongLong(raw);
	return value ? @(value) : nil;
}

NSArray *TGSavedMessageTags(NSDictionary *message) {
	NSDictionary *info = TGFlattenDictOf(message)[@"interaction_info"];
	if (![info isKindOfClass:NSDictionary.class])
		return [NSArray array];
	NSDictionary *reactions = TGFlattenDictOf(info)[@"reactions"];
	if (![reactions isKindOfClass:NSDictionary.class])
		return [NSArray array];
	NSArray *list = TGFlattenDictOf(reactions)[@"reactions"];
	if (![list isKindOfClass:NSArray.class])
		return [NSArray array];

	NSMutableArray *out = [NSMutableArray array];
	for (NSDictionary *reaction in TGFlattenCollectionOf(list)) {
		if (![reaction isKindOfClass:NSDictionary.class])
			continue;
		NSDictionary *type = TGFlattenDictOf(reaction)[@"type"];
		if (![type isKindOfClass:NSDictionary.class])
			continue;
		NSString *emoji = TGFlattenDictOf(type)[@"emoji"];
		if ([emoji isKindOfClass:NSString.class] && TGFlattenLength(emoji)) {
			[out addObject:emoji];
			continue;
		}
		NSNumber *customEmojiId = TGSavedTagCustomEmojiId(type);
		if (customEmojiId)
			[out addObject:[NSString stringWithFormat:@"custom:%lld", TGFlattenLongLong(customEmojiId)]];
	}
	return out;
}

NSDictionary *TGSavedFlattenTopic(NSDictionary *topic,
		NSString * (^resolveChatName)(int64_t chatId)) {
	if (![topic isKindOfClass:NSDictionary.class])
		return nil;
	NSNumber *topicId = TGFlattenDictOf(topic)[@"id"];
	if (![topicId isKindOfClass:NSNumber.class])
		return nil;

	NSDictionary *type = TGFlattenDictOf(topic)[@"type"];
	if (![type isKindOfClass:NSDictionary.class])
		type = [NSDictionary dictionary];
	NSString *typeName = TGFlattenStringOf(TGFlattenDictOf(type)[@"@type"]);
	if (![typeName isKindOfClass:NSString.class])
		typeName = @"";

	NSString *kind = @"fromChat";
	NSString *title = @"";
	int64_t originChatId = 0;

	switch (TDSavedMessagesTopicTypeKindForTypeName(typeName)) {
		case TDSavedMessagesTopicTypeKindSavedMessagesTopicTypeMyNotes: {
			kind = @"myNotes";
			title = TGL(@"DialogList.MyNotes", @"My Notes");
			break;
		}
		case TDSavedMessagesTopicTypeKindSavedMessagesTopicTypeAuthorHidden: {
			kind = @"authorHidden";
			title = TGL(@"ChatList.AuthorHidden", @"Author Hidden");
			break;
		}
		case TDSavedMessagesTopicTypeKindUnknown:
		case TDSavedMessagesTopicTypeKindSavedMessagesTopicTypeSavedFromChat: {
			NSNumber *chatId = TGFlattenDictOf(type)[@"chat_id"];
			if ([chatId isKindOfClass:NSNumber.class])
				originChatId = TGFlattenLongLong(chatId);
			NSString *known = resolveChatName ? resolveChatName(originChatId) : nil;
			if ([known isKindOfClass:NSString.class] && TGFlattenLength(known))
				title = known;
			break;
		}
	}

	NSDictionary *last = TGFlattenDictOf(topic)[@"last_message"];
	if (![last isKindOfClass:NSDictionary.class])
		last = [NSDictionary dictionary];

	NSString *draftText = @"";
	NSDictionary *draft = TGFlattenDictOf(topic)[@"draft_message"];
	if ([draft isKindOfClass:NSDictionary.class]) {
		NSDictionary *content = TGFlattenDictOf(draft)[@"content"];
		if ([content isKindOfClass:NSDictionary.class]) {
			NSDictionary *text = TGFlattenDictOf(content)[@"text"];
			if ([text isKindOfClass:NSDictionary.class] &&
				[TGFlattenDictOf(text)[@"text"] isKindOfClass:NSString.class])
				draftText = TGFlattenDictOf(text)[@"text"];
		}
	}

	return [NSDictionary dictionaryWithObjectsAndKeys:
			topicId, @"id",
		kind, @"kind",
		@(originChatId), @"chatId",
		title, @"title",
		TGSavedPreview(last) ?: @"", @"text",
		TGFlattenDictOf(last)[@"date"] ?: @(0), @"date",
		TGFlattenDictOf(last)[@"id"] ?: @(0), @"messageId",
		@(TGFlattenBool(TGFlattenDictOf(last)[@"is_outgoing"])), @"outgoing",
		@(TGFlattenBool(TGFlattenDictOf(topic)[@"is_pinned"])), @"isPinned",
		TGFlattenDictOf(topic)[@"order"] ?: @(0), @"order",
		draftText, @"draft",
		[draft isKindOfClass:NSDictionary.class] ? draft : (id)[NSNull null], @"draftMessage",
		nil];
}
