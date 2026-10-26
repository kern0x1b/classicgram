#import "TGFlattenChatList.h"
#import "TGFlattenValues.h"
#import "TDChatList.h"

NSDictionary *TGChatListObject(TGChatListId list) {
	if (list == TGChatListArchive)
		return @{@"@type" : @"chatListArchive"};
	if (list == TGChatListMain)
		return @{@"@type" : @"chatListMain"};
	return @{@"@type" : @"chatListFolder",
		@"chat_folder_id" : @((int)list)};
}

TGChatListId TGChatListIdFromObject(id object) {
	if (![object isKindOfClass:NSDictionary.class])
		return TGChatListMain;
	NSString *type = TGFlattenStringOf(TGFlattenDictOf(object)[@"@type"]);
	if (TDChatListKindForTypeName(type) == TDChatListKindChatListArchive)
		return TGChatListArchive;
	if (TDChatListKindForTypeName(type) == TDChatListKindChatListFolder)
		return (TGChatListId)TGFlattenInteger(TGFlattenDictOf(object)[@"chat_folder_id"]);
	return TGChatListMain;
}

NSString *TGPlainText(id formatted) {
	if ([formatted isKindOfClass:NSString.class])
		return formatted;
	if ([formatted isKindOfClass:NSDictionary.class]) {
		id text = TGFlattenDictOf(formatted)[@"text"];
		if ([text isKindOfClass:NSString.class])
			return text;
		if ([text isKindOfClass:NSDictionary.class])
			return TGPlainText(text);
	}
	return @"";
}

NSDictionary *TGChatFolderNamePayload(NSDictionary *wireName, NSString *title) {
	NSString *text = [title isKindOfClass:NSString.class] ? title : @"";
	if ([wireName isKindOfClass:NSDictionary.class] &&
		[TGFlattenStringOf(TGPlainText(wireName)) isEqualToString:text])
		return wireName;
	return @{@"@type" : @"chatFolderName",
		@"text" : @{@"@type" : @"formattedText", @"text" : text, @"entities" : @[]},
		@"animate_custom_emoji" : @(NO)};
}

NSInteger TGUnreadContributionForChatRow(NSDictionary *chat) {
	if (![chat isKindOfClass:NSDictionary.class])
		return 0;
	NSInteger unread = TGFlattenInteger(TGFlattenDictOf(chat)[@"unread"]);
	if (unread > 0)
		return unread;
	return TGFlattenBool(TGFlattenDictOf(chat)[@"markedUnread"]) ? 1 : 0;
}

NSInteger TGUnreadChatCountFromUpdate(NSDictionary *update, BOOL includesMuted) {
	if (![update isKindOfClass:NSDictionary.class])
		return 0;
	NSString *withUnread = includesMuted ? @"unread_count" : @"unread_unmuted_count";
	NSString *withMark = includesMuted ? @"marked_as_unread_count"
									   : @"marked_as_unread_unmuted_count";
	NSInteger unread = [update[withUnread] isKindOfClass:NSNumber.class]
		? TGFlattenInteger(update[withUnread])
		: 0;
	NSInteger marked = [update[withMark] isKindOfClass:NSNumber.class]
		? TGFlattenInteger(update[withMark])
		: 0;
	return MAX((NSInteger)0, unread) + MAX((NSInteger)0, marked);
}

NSInteger TGUnreadBadgeCountInChatRows(NSArray *chats, BOOL countsChats, BOOL includesMuted) {
	if (![chats isKindOfClass:NSArray.class])
		return 0;
	NSInteger total = 0;
	for (id entry in TGFlattenCollectionOf(chats)) {
		if (![entry isKindOfClass:NSDictionary.class])
			continue;
		NSDictionary *chat = (NSDictionary *)entry;
		if (TGFlattenBool(TGFlattenDictOf(chat)[@"isMuted"]) && !includesMuted)
			continue;
		NSInteger contribution = TGUnreadContributionForChatRow(chat);
		if (countsChats)
			total += contribution > 0 ? 1 : 0;
		else
			total += contribution;
	}
	return total;
}

BOOL TGChatFolderExclusionAllowsChat(NSDictionary *folder, NSDictionary *chat) {
	if (![folder isKindOfClass:NSDictionary.class] || ![chat isKindOfClass:NSDictionary.class])
		return YES;

	BOOL hasUnreadMention = TGFlattenInteger(TGFlattenDictOf(chat)[@"unreadMentionCount"]) > 0;
	if (!hasUnreadMention) {
		if (TGFlattenBool(TGFlattenDictOf(folder)[@"excludeMuted"]) && TGFlattenBool(TGFlattenDictOf(chat)[@"isMuted"]))
			return NO;
		if (TGFlattenBool(TGFlattenDictOf(folder)[@"excludeRead"])) {
			BOOL unread = TGFlattenInteger(TGFlattenDictOf(chat)[@"unread"]) > 0 || TGFlattenBool(TGFlattenDictOf(chat)[@"markedUnread"]);
			if (!unread)
				return NO;
		}
	}
	if (TGFlattenBool(TGFlattenDictOf(folder)[@"excludeArchived"]) && TGFlattenLongLong(TGFlattenDictOf(chat)[@"archiveOrder"]) > 0)
		return NO;
	return YES;
}
