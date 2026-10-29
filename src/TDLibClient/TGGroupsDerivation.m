#import "TGGroupsDerivation.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDLib.h"

static NSString *TGGroupsString(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

NSDictionary *TGGroupsMemberIdentity(TDMessageSender *sender) {
	BOOL isChat = sender.kind == TDMessageSenderKindMessageSenderChat;
	return @{
		@"isChat" : @(isChat),
		@"userId" : @(isChat ? 0 : ((TDMessageSenderUser *)sender).userId),
		@"chatId" : @(isChat ? ((TDMessageSenderChat *)sender).chatId : 0),
	};
}

NSDictionary *TGGroupsMemberRestriction(TDChatMemberStatus *status) {
	if (status.kind == TDChatMemberStatusKindChatMemberStatusRestricted) {
		TDChatMemberStatusRestricted *restricted = (TDChatMemberStatusRestricted *)status;
		return @{
			@"usesChatDefaults" : @NO,
			@"isRestricted" : @YES,
			@"untilDate" : @(restricted.restrictedUntilDate),
			@"permissions" : [restricted.permissions flagDictionary] ?: @{},
		};
	}
	if (status.kind == TDChatMemberStatusKindChatMemberStatusBanned)
		return @{
			@"usesChatDefaults" : @NO,
			@"isRestricted" : @YES,
			@"untilDate" : @(((TDChatMemberStatusBanned *)status).bannedUntilDate),
			@"permissions" : @{},
		};
	return @{
		@"usesChatDefaults" : @YES,
		@"isRestricted" : @NO,
		@"untilDate" : @0,
		@"permissions" : @{},
	};
}

NSDictionary *TGGroupsInviteLinkInfo(TDChatInviteLink *link) {
	if (!link)
		return nil;
	return @{
		@"link" : link.inviteLink ?: @"",
		@"name" : link.name ?: @"",
		@"creatorUserId" : @(link.creatorUserId),
		@"date" : @(link.date),
		@"expirationDate" : @(link.expirationDate),
		@"memberLimit" : @(link.memberLimit),
		@"memberCount" : @(link.memberCount),
		@"pendingJoinRequestCount" : @(link.pendingJoinRequestCount),
		@"createsJoinRequest" : @(link.createsJoinRequest),
		@"isPrimary" : @(link.isPrimary),
		@"isRevoked" : @(link.isRevoked),
	};
}

TDSupergroupMembersFilter *TGGroupsSupergroupMembersFilter(NSString *filter, NSString *query) {
	NSString *text = query ?: @"";
	if ([filter isEqualToString:@"administrators"])
		return [[TDSupergroupMembersFilterAdministrators alloc] init];
	if ([filter isEqualToString:@"restricted"])
		return [[TDSupergroupMembersFilterRestricted alloc] initWithQuery:text];
	if ([filter isEqualToString:@"banned"])
		return [[TDSupergroupMembersFilterBanned alloc] initWithQuery:text];
	if ([filter isEqualToString:@"bots"])
		return [[TDSupergroupMembersFilterBots alloc] init];
	if ([filter isEqualToString:@"contacts"])
		return [[TDSupergroupMembersFilterContacts alloc] initWithQuery:text];
	if (text.length)
		return [[TDSupergroupMembersFilterSearch alloc] initWithQuery:text];
	return [[TDSupergroupMembersFilterRecent alloc] init];
}

TDChatMembersFilter *TGGroupsChatMembersFilter(NSString *filter) {
	if ([filter isEqualToString:@"administrators"])
		return [[TDChatMembersFilterAdministrators alloc] init];
	if ([filter isEqualToString:@"restricted"])
		return [[TDChatMembersFilterRestricted alloc] init];
	if ([filter isEqualToString:@"banned"])
		return [[TDChatMembersFilterBanned alloc] init];
	if ([filter isEqualToString:@"bots"])
		return [[TDChatMembersFilterBots alloc] init];
	if ([filter isEqualToString:@"contacts"])
		return [[TDChatMembersFilterContacts alloc] init];
	return [[TDChatMembersFilterMembers alloc] init];
}

TDChatPermissions *TGGroupsChatPermissions(NSDictionary *flags) {
	return [TDChatPermissions objectWithFlags:flags];
}

TDChatAdministratorRights *TGGroupsAdministratorRights(NSDictionary *flags) {
	return [TDChatAdministratorRights objectWithFlags:flags];
}

BOOL TGGroupsChatPermissionsRestricted(TDChatPermissions *permissions) {
	if (!permissions)
		return NO;
	return !(permissions.canSendBasicMessages && permissions.canSendAudios && permissions.canSendDocuments
		&& permissions.canSendPhotos && permissions.canSendVideos && permissions.canSendVideoNotes
		&& permissions.canSendVoiceNotes && permissions.canSendPolls && permissions.canSendOtherMessages
		&& permissions.canAddLinkPreviews);
}

NSDictionary *TGGroupsBasicGroupInfo(int64_t chatId, TDChat *chat, TDBasicGroupFullInfo *full,
	TDBasicGroup *group) {
	return @{
		@"id" : @(chatId),
		@"title" : chat.title,
		@"description" : full.descriptionValue,
		@"isSupergroup" : @NO,
		@"isChannel" : @NO,
		@"isForum" : @NO,
		@"isBroadcastGroup" : @NO,
		@"memberCount" : @(group.memberCount),
		@"adminCount" : @(0),
		@"restrictedCount" : @(0),
		@"bannedCount" : @(0),
		@"slowModeDelay" : @(0),
		@"username" : @"",
		@"inviteLink" : full.inviteLink.inviteLink ?: @"",
		@"linkedChatId" : @(0),
		@"stickerSetId" : @(0),
		@"isAllHistoryAvailable" : @YES,
		@"hasHiddenMembers" : @NO,
		@"canHideMembers" : @(full.canHideMembers),
		@"hasAggressiveAntiSpam" : @NO,
		@"canToggleAggressiveAntiSpam" : @(full.canToggleAggressiveAntiSpam),
		@"hasDirectMessagesGroup" : @NO,
		@"directMessagesStarCount" : @(0),
		@"directMessagesChatId" : @(0),
		@"canSetStickerSet" : @NO,
		@"canGetMembers" : @YES,
		@"pendingJoinRequests" : @(0),
		@"myStatus" : TGGroupsStatusName(group.status),
		@"canBeEdited" : @NO,
		@"upgradedFromBasicGroup" : @(0),
		@"unrestrictBoostCount" : @(0),
		@"hasRestrictedSendPermissions" : @(TGGroupsChatPermissionsRestricted(chat.permissions)),
		@"hasAutomaticTranslation" : @NO,
		@"mainProfileTab" : @"",
		@"activeUsernames" : @[],
		@"disabledUsernames" : @[],
		@"editableUsername" : @"",
		@"videoChatGroupCallId" : @(chat.videoChat.groupCallId),
		@"videoChatHasParticipants" : @(chat.videoChat.hasParticipants),
		@"restrictionReason" : @"",
	};
}

NSDictionary *TGGroupsSupergroupInfo(int64_t chatId, TDChat *chat, TDSupergroup *group,
	TDSupergroupFullInfo *full) {
	return @{
		@"id" : @(chatId),
		@"title" : chat.title,
		@"description" : full.descriptionValue,
		@"isSupergroup" : @YES,
		@"isChannel" : @(group.isChannel),
		@"isForum" : @(group.isForum),
		@"isBroadcastGroup" : @(group.isBroadcastGroup),
		@"memberCount" : @(full.memberCount),
		@"adminCount" : @(full.administratorCount),
		@"restrictedCount" : @(full.restrictedCount),
		@"bannedCount" : @(full.bannedCount),
		@"slowModeDelay" : @(full.slowModeDelay),
		@"username" : group.usernames.activeUsernames.firstObject ?: @"",
		@"inviteLink" : full.inviteLink.inviteLink ?: @"",
		@"linkedChatId" : @(full.linkedChatId),
		@"stickerSetId" : @(full.stickerSetId),
		@"isAllHistoryAvailable" : @(full.isAllHistoryAvailable),
		@"hasHiddenMembers" : @(full.hasHiddenMembers),
		@"canHideMembers" : @(full.canHideMembers),
		@"hasAggressiveAntiSpam" : @(full.hasAggressiveAntiSpamEnabled),
		@"canToggleAggressiveAntiSpam" : @(full.canToggleAggressiveAntiSpam),
		@"hasDirectMessagesGroup" : @(group.hasDirectMessagesGroup),
		@"directMessagesStarCount" : @(group.paidMessageStarCount),
		@"directMessagesChatId" : @(full.directMessagesChatId),
		@"canSetStickerSet" : @(full.canSetStickerSet),
		@"canGetMembers" : @(full.canGetMembers),
		@"pendingJoinRequests" : @(full.inviteLink.pendingJoinRequestCount),
		@"myStatus" : TGGroupsStatusName(group.status),
		@"canBeEdited" : @NO,
		@"upgradedFromBasicGroup" : @(full.upgradedFromBasicGroupId),
		@"unrestrictBoostCount" : @(full.unrestrictBoostCount),
		@"hasRestrictedSendPermissions" : @(TGGroupsChatPermissionsRestricted(chat.permissions)),
		@"hasAutomaticTranslation" : @(group.hasAutomaticTranslation),
		@"mainProfileTab" : TGGroupsProfileTabName(full.mainProfileTab),
		@"activeUsernames" : group.usernames.activeUsernames ?: @[],
		@"disabledUsernames" : group.usernames.disabledUsernames ?: @[],
		@"editableUsername" : group.usernames.editableUsername ?: @"",
		@"videoChatGroupCallId" : @(chat.videoChat.groupCallId),
		@"videoChatHasParticipants" : @(chat.videoChat.hasParticipants),
		@"restrictionReason" : group.restrictionInfo.restrictionReason ?: @"",
	};
}

NSArray *TGGroupsAdministratorRightKeys(void) {
	static NSArray *keys = nil;
	if (!keys)
		keys = @[ @"can_manage_chat", @"can_change_info", @"can_post_messages",
			@"can_edit_messages", @"can_delete_messages", @"can_invite_users",
			@"can_restrict_members", @"can_pin_messages", @"can_manage_topics",
			@"can_promote_members", @"can_manage_video_chats", @"can_post_stories",
			@"can_edit_stories", @"can_delete_stories", @"can_manage_direct_messages",
			@"can_manage_tags", @"is_anonymous" ];
	return keys;
}

NSString *TGGroupsStatusName(TDChatMemberStatus *status) {
	switch (status.kind) {
		case TDChatMemberStatusKindChatMemberStatusCreator:
			return @"creator";
		case TDChatMemberStatusKindChatMemberStatusAdministrator:
			return @"administrator";
		case TDChatMemberStatusKindChatMemberStatusMember:
			return @"member";
		case TDChatMemberStatusKindChatMemberStatusRestricted:
			return @"restricted";
		case TDChatMemberStatusKindChatMemberStatusBanned:
			return @"banned";
		default:
			return @"left";
	}
}

NSString *TGGroupsProfileTabName(TDProfileTab *tab) {
	NSString *type = tab.typeName;
	if (![type hasPrefix:@"profileTab"] || type.length <= 10)
		return @"";
	return [[type substringFromIndex:10] lowercaseString];
}

NSString *TGTitleForAdministratorRightKey(NSString *key) {
	static NSDictionary *titles = nil;
	if (!titles)
		titles = @{
			@"can_manage_chat" : TGStr_GroupRights_ManageGroup(),
			@"can_change_info" : TGStr_GroupRights_ChangeInfo(),
			@"can_post_messages" : TGStr_GroupRights_PostMessages(),
			@"can_edit_messages" : TGStr_GroupRights_EditMessages(),
			@"can_delete_messages" : TGStr_GroupRights_DeleteMessages(),
			@"can_invite_users" : TGStr_GroupRights_AddUsers(),
			@"can_restrict_members" : TGStr_GroupRights_BanUsers(),
			@"can_pin_messages" : TGStr_GroupRights_PinMessages(),
			@"can_manage_topics" : TGStr_GroupRights_ManageTopics(),
			@"can_promote_members" : TGStr_GroupRights_AddNewAdmins(),
			@"can_manage_video_chats" : TGStr_GroupRights_ManageVoiceChats(),
			@"can_post_stories" : TGStr_GroupRights_PostStories(),
			@"can_edit_stories" : TGStr_GroupRights_EditStories(),
			@"can_delete_stories" : TGStr_GroupRights_DeleteStories(),
			@"can_manage_direct_messages" : TGStr_GroupRights_ManageDirectMessages(),
			@"can_manage_tags" : TGStr_GroupRights_ManageTags(),
			@"is_anonymous" : TGStr_GroupRights_RemainAnonymous(),
		};
	NSString *title = TGGroupsString(key).length ? titles[key] : nil;
	return title ?: (TGGroupsString(key).length ? key : @"");
}

NSString *TGTitleForMemberPermissionKey(NSString *key) {
	static NSDictionary *titles = nil;
	if (!titles)
		titles = @{
			@"can_send_basic_messages" : TGStr_GroupRights_SendMessages(),
			@"can_send_audios" : TGStr_GroupRights_SendMusic(),
			@"can_send_documents" : TGStr_GroupRights_SendFiles(),
			@"can_send_photos" : TGStr_GroupRights_SendPhotos(),
			@"can_send_videos" : TGStr_GroupRights_SendVideos(),
			@"can_send_video_notes" : TGStr_GroupRights_SendVideoMessages(),
			@"can_send_voice_notes" : TGStr_GroupRights_SendVoiceMessages(),
			@"can_send_polls" : TGStr_GroupRights_SendPolls(),
			@"can_send_other_messages" : TGStr_GroupRights_SendStickersAndGifs(),
			@"can_add_link_previews" : TGStr_GroupRights_EmbedLinks(),
			@"can_react_to_messages" : TGStr_GroupRights_AddReactions(),
			@"can_edit_tag" : TGStr_GroupRights_EditTags(),
			@"can_change_info" : TGStr_GroupRights_ChangeInfo(),
			@"can_invite_users" : TGStr_GroupRights_AddUsers(),
			@"can_pin_messages" : TGStr_GroupRights_PinMessages(),
			@"can_create_topics" : TGStr_GroupRights_CreateTopics(),
		};
	NSString *title = TGGroupsString(key).length ? titles[key] : nil;
	return title ?: (TGGroupsString(key).length ? key : @"");
}

NSDictionary *TGMentionCandidate(int64_t userId, NSString *username, NSString *firstName,
	NSString *lastName, NSString *fallbackName) {
	NSString *displayName = [[NSString stringWithFormat:@"%@ %@",
		TGGroupsString(firstName), TGGroupsString(lastName)]
		stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
	if (!displayName.length)
		displayName = TGGroupsString(fallbackName);
	if (!displayName.length)
		displayName = TGGroupsString(username);
	return @{
		@"id" : @(userId),
		@"username" : TGGroupsString(username),
		@"name" : displayName,
	};
}
