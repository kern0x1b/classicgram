#import "tg_update_replay_accessors.h"
#import "TDLib.h"
#import "TGClient+Private.h"
#import "TGClient+ChatList.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+ChatState.h"
#import "TGClient+ChatStore.h"
#import "TGClient+Premium.h"
#import "TGClient+SecretChats.h"
#import "TGClient+UserStatus.h"
#import "TGChatDerivation.h"
#import "TGChannelsDerivation.h"
#import "TGGroupsDerivation.h"
#import "TGUserStatusDerivation.h"
#import "TGUserDisplayName.h"
#import "TGChatListOutgoingState.h"
#import "TGChatListId.h"

@implementation TGReplayAccessor
@end

static void TGReplayAdd(NSMutableArray *list, NSString *name, TGReplayScope scope, TGReplayRead read) {
	TGReplayAccessor *accessor = [[TGReplayAccessor alloc] init];
	accessor.name = name;
	accessor.scope = scope;
	accessor.read = read;
	[list addObject:accessor];
}

static void TGReplayAddGlobal(NSMutableArray *list) {
	TGReplayAdd(list, @"me", TGReplayScopeGlobal, ^id(TGClient *c, int64_t i) { return c.me; });
	TGReplayAdd(list, @"chats.count", TGReplayScopeGlobal, ^id(TGClient *c, int64_t i) { return @(c.chats.count); });
	TGReplayAdd(list, @"archivedChats.count", TGReplayScopeGlobal, ^id(TGClient *c, int64_t i) { return @(c.archivedChats.count); });
	TGReplayAdd(list, @"archivedChats.firstObject.title", TGReplayScopeGlobal, ^id(TGClient *c, int64_t i) {
		return c.archivedChats.firstObject.title;
	});
	TGReplayAdd(list, @"folders", TGReplayScopeGlobal, ^id(TGClient *c, int64_t i) { return c.folders; });
	TGReplayAdd(list, @"folderIconNames", TGReplayScopeGlobal, ^id(TGClient *c, int64_t i) { return [c folderIconNames]; });
	TGReplayAdd(list, @"folderTagsEnabled", TGReplayScopeGlobal, ^id(TGClient *c, int64_t i) { return @(c.folderTagsEnabled); });
	TGReplayAdd(list, @"mainChatListPosition", TGReplayScopeGlobal, ^id(TGClient *c, int64_t i) { return @(c.mainChatListPosition); });
	TGReplayAdd(list, @"closeBirthdayUsers", TGReplayScopeGlobal, ^id(TGClient *c, int64_t i) { return c.closeBirthdayUsers; });
	TGReplayAdd(list, @"connectionState", TGReplayScopeGlobal, ^id(TGClient *c, int64_t i) { return @(c.connectionState); });
	TGReplayAdd(list, @"authState", TGReplayScopeGlobal, ^id(TGClient *c, int64_t i) { return @(c.authState); });
	TGReplayAdd(list, @"savedMessagesChatId", TGReplayScopeGlobal, ^id(TGClient *c, int64_t i) { return @([c savedMessagesChatId]); });
	TGReplayAdd(list, @"isPremiumAccount", TGReplayScopeGlobal, ^id(TGClient *c, int64_t i) { return @([c isPremiumAccount]); });
	TGReplayAdd(list, @"chatListsAreLoaded", TGReplayScopeGlobal, ^id(TGClient *c, int64_t i) { return @([c chatListsAreLoaded]); });
	TGReplayAdd(list, @"unreadSummaryForList(main)", TGReplayScopeGlobal, ^id(TGClient *c, int64_t i) {
		return [c unreadSummaryForList:TGChatListMain];
	});
	TGReplayAdd(list, @"unreadSummaryForList(archive)", TGReplayScopeGlobal, ^id(TGClient *c, int64_t i) {
		return [c unreadSummaryForList:TGChatListArchive];
	});
	TGReplayAdd(list, @"unreadBadgeCountForChats(all)", TGReplayScopeGlobal, ^id(TGClient *c, int64_t i) {
		return @([c unreadBadgeCountForChats:c.chats countsChats:YES includesMuted:NO]);
	});
}

static void TGReplayAddChatStore(NSMutableArray *list) {
	TGReplayAdd(list, @"chatForId", TGReplayScopeChat, ^id(TGClient *c, int64_t i) { return [c chatForId:i]; });
	TGReplayAdd(list, @"chatInfoForId", TGReplayScopeChat, ^id(TGClient *c, int64_t i) { return [c chatInfoForId:i]; });
	TGReplayAdd(list, @"cachedTitleForChatId", TGReplayScopeChat, ^id(TGClient *c, int64_t i) { return [c cachedTitleForChatId:i]; });
	TGReplayAdd(list, @"photoFileIdForChat", TGReplayScopeChat, ^id(TGClient *c, int64_t i) { return [c photoFileIdForChat:i]; });
	TGReplayAdd(list, @"secretChatIdForChat", TGReplayScopeChat, ^id(TGClient *c, int64_t i) { return @([c secretChatIdForChat:i]); });
	TGReplayAdd(list, @"isSecretChat", TGReplayScopeChat, ^id(TGClient *c, int64_t i) { return @([c isSecretChat:i]); });
	TGReplayAdd(list, @"secretChatUserIdForChat", TGReplayScopeChat, ^id(TGClient *c, int64_t i) {
		return @([c secretChatUserIdForChat:i]);
	});
	TGReplayAdd(list, @"unreadCountInChat", TGReplayScopeChat, ^id(TGClient *c, int64_t i) { return @([c unreadCountInChat:i]); });
	TGReplayAdd(list, @"isChatMarkedAsUnread", TGReplayScopeChat, ^id(TGClient *c, int64_t i) { return @([c isChatMarkedAsUnread:i]); });
	TGReplayAdd(list, @"lastMessageIdInChat", TGReplayScopeChat, ^id(TGClient *c, int64_t i) { return @([c lastMessageIdInChat:i]); });
	TGReplayAdd(list, @"lastReadOutgoingMessageInChat", TGReplayScopeChat, ^id(TGClient *c, int64_t i) {
		return @([c lastReadOutgoingMessageInChat:i]);
	});
	TGReplayAdd(list, @"lastReadIncomingMessageInChat", TGReplayScopeChat, ^id(TGClient *c, int64_t i) {
		return @([c lastReadIncomingMessageInChat:i]);
	});
	TGReplayAdd(list, @"cachedPremiumForChatId", TGReplayScopeChat, ^id(TGClient *c, int64_t i) { return @([c cachedPremiumForChatId:i]); });
	TGReplayAdd(list, @"cachedCredibilityForChatId", TGReplayScopeChat, ^id(TGClient *c, int64_t i) {
		return [c cachedCredibilityForChatId:i];
	});
	TGReplayAdd(list, @"primaryFolderTagForChatId", TGReplayScopeChat, ^id(TGClient *c, int64_t i) {
		return [c primaryFolderTagForChatId:i];
	});
	TGReplayAdd(list, @"activeVideoChatGroupCallIdForChat", TGReplayScopeChat, ^id(TGClient *c, int64_t i) {
		return @([c activeVideoChatGroupCallIdForChat:i]);
	});
	TGReplayAdd(list, @"videoChatHasParticipantsForChat", TGReplayScopeChat, ^id(TGClient *c, int64_t i) {
		return @([c videoChatHasParticipantsForChat:i]);
	});
	TGReplayAdd(list, @"supergroupForChat", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return [c supergroupForChat:[c chatForId:i]];
	});
	TGReplayAdd(list, @"isForumChat", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return @([c isForumChat:[c chatForId:i]]);
	});
	TGReplayAdd(list, @"isAdministeredDirectMessagesChat", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return @([c isAdministeredDirectMessagesChat:[c chatForId:i]]);
	});
	TGReplayAdd(list, @"previewTextForChat", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return [c previewTextForChat:[c chatForId:i]];
	});
	TGReplayAdd(list, @"chatActionPhraseForChatId", TGReplayScopeChat, ^id(TGClient *c, int64_t i) {
		return [c chatActionPhraseForChatId:i];
	});
	TGReplayAdd(list, @"isOnlineChat", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return @([c isOnlineChat:[c chatForId:i]]);
	});
	TGReplayAdd(list, @"effectiveMutedForChat", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return @([c effectiveMutedForChat:[c chatForId:i]]);
	});
}

static void TGReplayAddChatDerivations(NSMutableArray *list) {
	TGReplayAdd(list, @"TGChatTitle", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return TGChatTitle([c chatForId:i], [c savedMessagesChatId]);
	});
	TGReplayAdd(list, @"TGChatIsSavedMessages", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return @(TGChatIsSavedMessages([c chatForId:i], [c savedMessagesChatId]));
	});
	TGReplayAdd(list, @"TGChatPhotoFileId", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return TGChatPhotoFileId([c chatForId:i], [c savedMessagesChatId]);
	});
	TGReplayAdd(list, @"TGChatPhotoKey", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) { return TGChatPhotoKey([c chatForId:i]); });
	TGReplayAdd(list, @"TGChatMinithumbnailBase64", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return TGChatMinithumbnailBase64([c chatForId:i]);
	});
	TGReplayAdd(list, @"TGChatDraftText", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) { return TGChatDraftText([c chatForId:i]); });
	TGReplayAdd(list, @"TGChatUnreadContribution", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return @(TGChatUnreadContribution([c chatForId:i]));
	});
	TGReplayAdd(list, @"TGChatIsMuted", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return @(TGChatIsMuted([c chatForId:i], 0));
	});
	TGReplayAdd(list, @"TGChatNotificationScope", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return TGChatNotificationScope([c chatForId:i]);
	});
	TGReplayAdd(list, @"TGChatIsPublicServiceAnnouncement", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return @(TGChatIsPublicServiceAnnouncement([c chatForId:i]));
	});
	TGReplayAdd(list, @"TGChatPublicServiceAnnouncementText", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return TGChatPublicServiceAnnouncementText([c chatForId:i]);
	});
	TGReplayAdd(list, @"TGChatListOutgoingState", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return TGChatListOutgoingState([c chatForId:i].lastMessage, YES);
	});
	TGReplayAdd(list, @"TGChatIsPinnedInMain", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return @(TGChatIsPinnedInMain([c chatForId:i]));
	});
	TGReplayAdd(list, @"TGChatIsPinnedInArchive", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return @(TGChatIsPinnedInArchive([c chatForId:i]));
	});
	TGReplayAdd(list, @"TGChatIsGroup", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) { return @(TGChatIsGroup([c chatForId:i])); });
	TGReplayAdd(list, @"TGChatIsChannel", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return @(TGChatIsChannel([c chatForId:i]));
	});
	TGReplayAdd(list, @"TGChatIsPrivate", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) { return @(TGChatIsPrivate([c chatForId:i])); });
	TGReplayAdd(list, @"TGChatIsSecret", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) { return @(TGChatIsSecret([c chatForId:i])); });
	TGReplayAdd(list, @"TGChatSupergroupId", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return @(TGChatSupergroupId([c chatForId:i]));
	});
	TGReplayAdd(list, @"TGChatBasicGroupId", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return @(TGChatBasicGroupId([c chatForId:i]));
	});
	TGReplayAdd(list, @"TGChatMainListOrder", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return @(TGChatMainListOrder([c chatForId:i]));
	});
	TGReplayAdd(list, @"TGChatArchiveListOrder", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return @(TGChatArchiveListOrder([c chatForId:i]));
	});
	TGReplayAdd(list, @"TGChatFolderExclusionAllows", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return @(TGChatFolderExclusionAllows(nil, [c chatForId:i], NO));
	});
	TGReplayAdd(list, @"unreadBadgeCountForChats(chat)", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return @([c unreadBadgeCountForChats:@[[c chatForId:i]] countsChats:YES includesMuted:YES]);
	});
}

static void TGReplayAddTypedChatReads(NSMutableArray *list) {
	TGReplayAdd(list, @"chat.title", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) { return [c chatForId:i].title; });
	TGReplayAdd(list, @"chat.unreadCount", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) { return @([c chatForId:i].unreadCount); });
	TGReplayAdd(list, @"chat.unreadMentionCount", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return @([c chatForId:i].unreadMentionCount);
	});
	TGReplayAdd(list, @"chat.unreadReactionCount", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return @([c chatForId:i].unreadReactionCount);
	});
	TGReplayAdd(list, @"chat.lastReadOutboxMessageId", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return @([c chatForId:i].lastReadOutboxMessageId);
	});
	TGReplayAdd(list, @"chat.lastMessage.date", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return @([c chatForId:i].lastMessage.date);
	});
	TGReplayAdd(list, @"chat.lastMessage.isOutgoing", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return @([c chatForId:i].lastMessage.isOutgoing);
	});
	TGReplayAdd(list, @"chat.notificationSettings.muteFor", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return @([c chatForId:i].notificationSettings.muteFor);
	});
	TGReplayAdd(list, @"chat.positions.count", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return @([c chatForId:i].positions.count);
	});
	TGReplayAdd(list, @"chat.draftMessage", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) { return [c chatForId:i].draftMessage; });
	TGReplayAdd(list, @"chat.messageAutoDeleteTime", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return @([c chatForId:i].messageAutoDeleteTime);
	});
}

static void TGReplayAddSupergroupReads(NSMutableArray *list) {
	TGReplayAdd(list, @"supergroup.memberCount", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return @([c supergroupForChat:[c chatForId:i]].memberCount);
	});
	TGReplayAdd(list, @"supergroup.isForum", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return @([c supergroupForChat:[c chatForId:i]].isForum);
	});
	TGReplayAdd(list, @"TGGroupsStatusName(supergroup.status)", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return TGGroupsStatusName([c supergroupForChat:[c chatForId:i]].status);
	});
	TGReplayAdd(list, @"TGChannelsSignatureInfo", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		TDSupergroup *group = [c supergroupForChat:[c chatForId:i]];
		return group ? TGChannelsSignatureInfo(group) : nil;
	});
	TGReplayAdd(list, @"TGChannelsSimilarChatEntry", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		return TGChannelsSimilarChatEntry([c chatForId:i]);
	});
	TGReplayAdd(list, @"TGGroupsSupergroupInfo", TGReplayScopeStoredChat, ^id(TGClient *c, int64_t i) {
		TDChat *chat = [c chatForId:i];
		TDSupergroup *group = [c supergroupForChat:chat];
		return group ? TGGroupsSupergroupInfo(i, chat, group, nil) : nil;
	});
}

static void TGReplayAddUserReads(NSMutableArray *list) {
	TGReplayAdd(list, @"nameForUserId", TGReplayScopeUser, ^id(TGClient *c, int64_t i) { return [c nameForUserId:i]; });
	TGReplayAdd(list, @"usernameForUserId", TGReplayScopeUser, ^id(TGClient *c, int64_t i) { return [c usernameForUserId:i]; });
	TGReplayAdd(list, @"cachedPresenceForUserId", TGReplayScopeUser, ^id(TGClient *c, int64_t i) { return [c cachedPresenceForUserId:i]; });
	TGReplayAdd(list, @"usersById", TGReplayScopeUser, ^id(TGClient *c, int64_t i) { return c.usersById[@(i)]; });
	TGReplayAdd(list, @"userRecord.firstName", TGReplayScopeUser, ^id(TGClient *c, int64_t i) {
		return c.userRecordsById[@(i)].firstName;
	});
	TGReplayAdd(list, @"userRecord.usernames", TGReplayScopeUser, ^id(TGClient *c, int64_t i) {
		return c.userRecordsById[@(i)].usernames.activeUsernames.firstObject;
	});
	TGReplayAdd(list, @"userRecord.status", TGReplayScopeUser, ^id(TGClient *c, int64_t i) {
		return [TGUserPresence presenceForStatus:c.userRecordsById[@(i)].status];
	});
	TGReplayAdd(list, @"userRecord.isContact", TGReplayScopeUser, ^id(TGClient *c, int64_t i) {
		return @(c.userRecordsById[@(i)].isContact);
	});
	TGReplayAdd(list, @"TGUserDisplayName(rawJSON)", TGReplayScopeUser, ^id(TGClient *c, int64_t i) {
		return TGUserDisplayName(c.userRecordsById[@(i)].rawJSON);
	});
	TGReplayAdd(list, @"TGActiveUsername", TGReplayScopeUser, ^id(TGClient *c, int64_t i) {
		return TGActiveUsername(c.userRecordsById[@(i)]);
	});
	TGReplayAdd(list, @"isPremiumUser(rawJSON)", TGReplayScopeUser, ^id(TGClient *c, int64_t i) {
		return @([TGClient isPremiumUser:c.userRecordsById[@(i)].rawJSON]);
	});
}

NSArray<TGReplayAccessor *> *TGReplayAccessors(void) {
	static NSArray<TGReplayAccessor *> *accessors = nil;
	if (!accessors) {
		NSMutableArray<TGReplayAccessor *> *list = [NSMutableArray array];
		TGReplayAddGlobal(list);
		TGReplayAddChatStore(list);
		TGReplayAddChatDerivations(list);
		TGReplayAddTypedChatReads(list);
		TGReplayAddSupergroupReads(list);
		TGReplayAddUserReads(list);
		accessors = list;
	}
	return accessors;
}
