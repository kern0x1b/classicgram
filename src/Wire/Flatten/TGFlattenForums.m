#import "TGFlattenForums.h"
#import "TGFlattenMessage.h"
#import "TGDisappearingMedia.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDMessageContent.h"
#import "TDMessageSender.h"
#import "TDForumTopic.h"
#import "TDForumTopicIcon.h"
#import "TDForumTopicInfo.h"
#import "TDMessage.h"
#import "TDMessageSenderChat.h"
#import "TDMessageSenderUser.h"
#import "TDChatNotificationSettings.h"
#import "TDNotificationType.h"
#import "TDMessageTopic.h"
#import "TGFlattenValues.h"

NSString *TGForumsMessagePreview(NSDictionary *message) {
	if (![message isKindOfClass:NSDictionary.class])
		return @"";
	NSDictionary *content = TGFlattenDictOf(message)[@"content"];
	if (![content isKindOfClass:NSDictionary.class])
		return @"";
	NSString *type = TGFlattenStringOf(TGFlattenDictOf(content)[@"@type"]);
	if (![type isKindOfClass:NSString.class])
		return @"";
	if (TGMessageDisappears(message)) {
		NSString *disappearing = TGDisappearingMediaLabel(type);
		if (disappearing)
			return disappearing;
	}
	NSDictionary *text = TGFlattenDictOf(content)[@"text"];
	if ([text isKindOfClass:NSDictionary.class]) {
		NSString *body = TGFlattenDictOf(text)[@"text"];
		if ([body isKindOfClass:NSString.class])
			return body;
	}
	NSDictionary *caption = TGFlattenDictOf(content)[@"caption"];
	if ([caption isKindOfClass:NSDictionary.class]) {
		NSString *body = TGFlattenDictOf(caption)[@"text"];
		if ([body isKindOfClass:NSString.class] && TGFlattenLength(body))
			return body;
	}
	TDMessageContentKind contentKind = TDMessageContentKindForTypeName(type);
	switch (contentKind) {
		case TDMessageContentKindMessagePhoto:
			return TGStr_Message_Photo();
		case TDMessageContentKindMessageVideo:
			return TGStr_Message_Video();
		case TDMessageContentKindMessageVideoNote:
			return TGStr_Message_VideoMessage();
		case TDMessageContentKindMessageVoiceNote:
			return TGStr_Message_Audio();
		case TDMessageContentKindMessageAudio:
			return TGStr_SharedMedia_CategoryOther();
		case TDMessageContentKindMessageDocument:
			return TGStr_Message_File();
		case TDMessageContentKindMessageSticker:
			return TGStr_Message_Sticker();
		case TDMessageContentKindMessageAnimation:
			return TGStr_Message_Animation();
		case TDMessageContentKindMessageLocation:
			return TGStr_Message_Location();
		case TDMessageContentKindMessageContact:
			return TGStr_Message_Contact();
		case TDMessageContentKindMessagePoll:
			return TGStr_Watch_Message_Poll();
		case TDMessageContentKindMessageForumTopicCreated:
			return TGStr_Notification_ForumTopicCreated();
		case TDMessageContentKindMessageForumTopicEdited: {
			NSString *name = TGFlattenDictOf(content)[@"name"];
			if ([name isKindOfClass:NSString.class] && TGFlattenLength(name))
				return TGStr_Notification_ForumTopicRenamed(name);
			if (TGFlattenBool(TGFlattenDictOf(content)[@"edit_icon_custom_emoji_id"]))
				return TGStr_Notification_ForumTopicIconOnlyChanged();
			return @"";
		}
		default:
			break;
	}
	return TGMessageContentKindLabel(content) ?: @"";
}

NSNumber *TGForumsSenderId(TDMessageSender *sender) {
	if (sender.kind == TDMessageSenderKindMessageSenderChat)
		return @(((TDMessageSenderChat *)sender).chatId);
	return @(((TDMessageSenderUser *)sender).userId);
}

BOOL TGForumsSenderIsChat(TDMessageSender *sender) {
	return sender.kind == TDMessageSenderKindMessageSenderChat;
}

static NSDictionary *TGForumsRow(TDForumTopicInfo *info, TDForumTopic *topic, int64_t chatId) {
	if (!info)
		return nil;
	int64_t ownerId = info.chatId ? info.chatId : chatId;
	TDMessage *last = topic.lastMessage;
	return [NSDictionary dictionaryWithObjectsAndKeys:
			@(info.forumTopicId), @"topicId",
		@(info.forumTopicId), @"threadId",
		@(ownerId), @"chatId",
		info.name, @"name",
		TGForumsMessagePreview(last.rawJSON) ?: @"", @"text",
		@(last.date), @"date",
		@(topic.unreadCount), @"unread",
		@(topic.unreadMentionCount), @"unreadMentions",
		@(topic.unreadReactionCount), @"unreadReactions",
		@(info.isGeneral), @"isGeneral",
		@(info.isClosed), @"isClosed",
		@(info.isHidden), @"isHidden",
		@(topic.isPinned), @"isPinned",
		@(info.isOutgoing), @"isOutgoing",
		@(info.icon.color), @"iconColor",
		@(info.icon.customEmojiId), @"iconEmojiId",
		@(topic.notificationSettings.muteFor), @"muteFor",
		@(info.creationDate), @"creationDate",
		TGForumsSenderId(info.creatorId), @"creatorId",
		@(TGForumsSenderIsChat(info.creatorId)), @"creatorIsChat",
		@(topic.order), @"order",
		nil];
}

NSDictionary *TGForumsFlattenTopic(TDForumTopic *topic, int64_t chatId) {
	return TGForumsRow(topic.info, topic, chatId);
}

NSDictionary *TGForumsFlattenTopicInfo(TDForumTopicInfo *info, int64_t chatId) {
	return TGForumsRow(info, nil, chatId);
}
