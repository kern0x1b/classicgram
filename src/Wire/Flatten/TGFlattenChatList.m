#import "TGFlattenChatList.h"
#import "TGFlattenValues.h"
#import "TDChat.h"
#import "TDChatFolder.h"
#import "TDChatFolderInfo.h"
#import "TDChatFolderInviteLink.h"
#import "TDChatFolderInviteLinkInfo.h"
#import "TDChatFolderName.h"
#import "TDChatList.h"
#import "TDChatListArchive.h"
#import "TDChatListFolder.h"
#import "TDChatListMain.h"
#import "TDChatPosition.h"
#import "TDChatSource.h"
#import "TDChatSourcePublicServiceAnnouncement.h"
#import "TDChatFolderIcon.h"
#import "TDChatNotificationSettings.h"
#import "TDDraftMessage.h"
#import "TDDraftMessageContent.h"
#import "TDDraftMessageContentText.h"
#import "TDFormattedText.h"

TDChatList *TGChatListToTD(TGChatListId list) {
	if (list == TGChatListArchive)
		return [[TDChatListArchive alloc] init];
	if (list == TGChatListMain)
		return [[TDChatListMain alloc] init];
	return [[TDChatListFolder alloc] initWithChatFolderId:(int32_t)list];
}

TGChatListId TGChatListIdFromTD(TDChatList *list) {
	switch (list.kind) {
		case TDChatListKindChatListArchive:
			return TGChatListArchive;
		case TDChatListKindChatListFolder:
			return (TGChatListId)((TDChatListFolder *)list).chatFolderId;
		default:
			return TGChatListMain;
	}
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

TDChatFolderName *TGChatFolderNameForTitle(TDChatFolderName *wireName, NSString *title) {
	NSString *text = title ?: @"";
	if ([wireName isKindOfClass:TDChatFolderName.class] && [wireName.text.text isEqualToString:text])
		return wireName;
	TDFormattedText *formatted = [[TDFormattedText alloc] initWithText:text entities:@[]];
	return [[TDChatFolderName alloc] initWithText:formatted animateCustomEmoji:NO];
}

static NSString *TGChatFolderNameText(TDChatFolderName *name) {
	return name.text.text ?: @"";
}

NSDictionary *TGChatFolderRow(TDChatFolder *folder, NSNumber *folderId) {
	if (!folder)
		return nil;
	NSMutableDictionary *row = [NSMutableDictionary dictionary];
	if (folderId)
		row[@"id"] = folderId;
	row[@"title"] = TGChatFolderNameText(folder.name);
	if (folder.name)
		row[@"wireName"] = folder.name;
	row[@"icon"] = folder.icon.name ?: @"";
	row[@"colorId"] = @(folder.colorId);
	row[@"isShareable"] = @(folder.isShareable);
	row[@"pinnedChatIds"] = folder.pinnedChatIds;
	row[@"includedChatIds"] = folder.includedChatIds;
	row[@"excludedChatIds"] = folder.excludedChatIds;
	row[@"excludeMuted"] = @(folder.excludeMuted);
	row[@"excludeRead"] = @(folder.excludeRead);
	row[@"excludeArchived"] = @(folder.excludeArchived);
	row[@"includeContacts"] = @(folder.includeContacts);
	row[@"includeNonContacts"] = @(folder.includeNonContacts);
	row[@"includeBots"] = @(folder.includeBots);
	row[@"includeGroups"] = @(folder.includeGroups);
	row[@"includeChannels"] = @(folder.includeChannels);
	return row;
}

NSDictionary *TGChatFolderInviteLinkRow(TDChatFolderInviteLink *link) {
	if (!link)
		return nil;
	return @{@"link" : link.inviteLink,
		@"name" : link.name,
		@"chatIds" : link.chatIds};
}

NSDictionary *TGChatFolderInviteLinkInfoRow(TDChatFolderInviteLinkInfo *info) {
	if (!info)
		return nil;
	TDChatFolderInfo *folder = info.chatFolderInfo;
	return @{@"title" : TGChatFolderNameText(folder.name),
		@"icon" : folder.icon.name ?: @"",
		@"folderId" : @(folder.identifier),
		@"missingChatIds" : info.missingChatIds,
		@"addedChatIds" : info.addedChatIds};
}

static NSString *TGChatListDraftText(TDDraftMessage *draft) {
	TDDraftMessageContent *content = draft.content;
	if (content.kind != TDDraftMessageContentKindDraftMessageContentText)
		return @"";
	return ((TDDraftMessageContentText *)content).text.text ?: @"";
}

NSDictionary *TGChatListDetailRow(TDChat *chat) {
	if (!chat)
		return nil;
	BOOL pinned = NO;
	NSString *source = @"";
	NSString *sourceText = @"";
	for (TDChatPosition *position in chat.positions) {
		if (position.list.kind == TDChatListKindChatListMain)
			pinned = position.isPinned;
		TDChatSource *origin = position.source;
		if (origin.kind == TDChatSourceKindChatSourcePublicServiceAnnouncement) {
			source = @"psa";
			sourceText = ((TDChatSourcePublicServiceAnnouncement *)origin).text;
		} else if (origin.kind == TDChatSourceKindChatSourceMtprotoProxy) {
			source = @"proxy";
		}
	}
	BOOL muted = chat.notificationSettings.muteFor > 0;
	return @{@"draft" : TGChatListDraftText(chat.draftMessage),
		@"markedUnread" : @(chat.isMarkedAsUnread),
		@"unread" : @(chat.unreadCount),
		@"isPinned" : @(pinned),
		@"isMuted" : @(muted),
		@"source" : source,
		@"sourceText" : sourceText};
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
