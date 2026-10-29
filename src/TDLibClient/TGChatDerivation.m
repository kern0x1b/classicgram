#import "TGChatDerivation.h"
#import "TDLib.h"
#import "TGFlattenChatState.h"
#import "TGBase64.h"
#import "TGStrings.h"

TDChat *_Nullable TGChatFromNewChatUpdate(NSDictionary *update) {
	return [TDChat objectWithJSON:update[@"chat"]];
}

BOOL TGChatIsPrivate(TDChat *chat) {
	return chat.type.kind == TDChatTypeKindChatTypePrivate;
}

BOOL TGChatIsSecret(TDChat *chat) {
	return chat.type.kind == TDChatTypeKindChatTypeSecret;
}

BOOL TGChatIsChannel(TDChat *chat) {
	return chat.type.kind == TDChatTypeKindChatTypeSupergroup &&
		((TDChatTypeSupergroup *)chat.type).isChannel;
}

BOOL TGChatIsGroup(TDChat *chat) {
	return chat.type && !TGChatIsPrivate(chat) && !TGChatIsSecret(chat);
}

int64_t TGChatSupergroupId(TDChat *chat) {
	return chat.type.kind == TDChatTypeKindChatTypeSupergroup
		? ((TDChatTypeSupergroup *)chat.type).supergroupId
		: 0;
}

int64_t TGChatBasicGroupId(TDChat *chat) {
	return chat.type.kind == TDChatTypeKindChatTypeBasicGroup
		? ((TDChatTypeBasicGroup *)chat.type).basicGroupId
		: 0;
}

BOOL TGChatIsSavedMessages(TDChat *chat, int64_t savedChatId) {
	return savedChatId != 0 && chat.identifier == savedChatId;
}

NSString *TGChatTitle(TDChat *chat, int64_t savedChatId) {
	if (TGChatIsSavedMessages(chat, savedChatId))
		return TGStr_Settings_SavedMessages();
	return chat.title ?: @"";
}

static TDChatPosition *TGChatPositionInList(TDChat *chat, TDChatListKind kind) {
	for (TDChatPosition *position in chat.positions) {
		if (position.list.kind == kind)
			return position;
	}
	return nil;
}

int64_t TGChatMainListOrder(TDChat *chat) {
	return TGChatPositionInList(chat, TDChatListKindChatListMain).order;
}

int64_t TGChatArchiveListOrder(TDChat *chat) {
	return TGChatPositionInList(chat, TDChatListKindChatListArchive).order;
}

BOOL TGChatIsPinnedInMain(TDChat *chat) {
	return TGChatPositionInList(chat, TDChatListKindChatListMain).isPinned;
}

BOOL TGChatIsPinnedInArchive(TDChat *chat) {
	return TGChatPositionInList(chat, TDChatListKindChatListArchive).isPinned;
}

NSString *TGChatNotificationScope(TDChat *chat) {
	return TGScopeForChatFlags(TGChatIsChannel(chat), TGChatIsGroup(chat));
}

BOOL TGChatIsMuted(TDChat *chat, long long scopeDefaultMuteFor) {
	TDChatNotificationSettings *settings = chat.notificationSettings;
	return TGEffectiveChatMuted(settings.useDefaultMuteFor, settings.muteFor, scopeDefaultMuteFor);
}

NSNumber *TGChatPhotoFileId(TDChat *chat, int64_t savedChatId) {
	if (TGChatIsSavedMessages(chat, savedChatId))
		return nil;
	TDFile *small = chat.photo.small;
	return small ? @(small.identifier) : nil;
}

NSString *TGChatPhotoKey(TDChat *chat) {
	NSString *key = chat.photo.small.remote.uniqueId;
	return key.length ? key : nil;
}

NSString *TGChatDraftText(TDChat *chat) {
	TDDraftMessageContent *content = chat.draftMessage.content;
	if (content.kind != TDDraftMessageContentKindDraftMessageContentText)
		return @"";
	return ((TDDraftMessageContentText *)content).text.text ?: @"";
}

NSInteger TGChatUnreadContribution(TDChat *chat) {
	if (chat.unreadCount > 0)
		return chat.unreadCount;
	return chat.isMarkedAsUnread ? 1 : 0;
}

NSInteger TGChatUnreadBadgeCount(NSArray<TDChat *> *chats, BOOL countsChats, BOOL includesMuted,
	BOOL (^isMuted)(TDChat *chat)) {
	NSInteger total = 0;
	for (TDChat *chat in chats) {
		if (!includesMuted && isMuted(chat))
			continue;
		NSInteger contribution = TGChatUnreadContribution(chat);
		total += countsChats ? (contribution > 0 ? 1 : 0) : contribution;
	}
	return total;
}

BOOL TGChatFolderExclusionAllows(NSDictionary *folder, TDChat *chat, BOOL muted) {
	if (![folder isKindOfClass:NSDictionary.class] || !chat)
		return YES;

	if (chat.unreadMentionCount <= 0) {
		if ([folder[@"excludeMuted"] boolValue] && muted)
			return NO;
		if ([folder[@"excludeRead"] boolValue] && chat.unreadCount <= 0 && !chat.isMarkedAsUnread)
			return NO;
	}
	if ([folder[@"excludeArchived"] boolValue] && TGChatArchiveListOrder(chat) > 0)
		return NO;
	return YES;
}

NSString *_Nullable TGChatMinithumbnailBase64(TDChat *chat) {
	NSData *data = chat.photo.minithumbnail.data;
	return data.length ? TGBase64Encode(data) : nil;
}

BOOL TGChatIsPublicServiceAnnouncement(TDChat *chat) {
	for (TDChatPosition *position in chat.positions) {
		if (position.source.kind == TDChatSourceKindChatSourcePublicServiceAnnouncement)
			return YES;
	}
	return NO;
}

NSString *TGChatPublicServiceAnnouncementText(TDChat *chat) {
	NSString *text = @"";
	for (TDChatPosition *position in chat.positions) {
		TDChatSource *origin = position.source;
		if (origin.kind == TDChatSourceKindChatSourcePublicServiceAnnouncement)
			text = ((TDChatSourcePublicServiceAnnouncement *)origin).text ?: @"";
	}
	return text;
}
