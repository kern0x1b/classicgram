#import "TGGroupsDerivation.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDLib.h"

static NSString *TGGroupsString(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

TGGroupMemberIdentity TGGroupsMemberIdentity(TDMessageSender *sender) {
	BOOL isChat = sender.kind == TDMessageSenderKindMessageSenderChat;
	TGGroupMemberIdentity identity;
	identity.isChat = isChat;
	identity.userId = isChat ? 0 : ((TDMessageSenderUser *)sender).userId;
	identity.chatId = isChat ? ((TDMessageSenderChat *)sender).chatId : 0;
	return identity;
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

BOOL TGGroupsChatPermissionsRestricted(TDChatPermissions *permissions) {
	if (!permissions)
		return NO;
	return !(permissions.canSendBasicMessages && permissions.canSendAudios && permissions.canSendDocuments
		&& permissions.canSendPhotos && permissions.canSendVideos && permissions.canSendVideoNotes
		&& permissions.canSendVoiceNotes && permissions.canSendPolls && permissions.canSendOtherMessages
		&& permissions.canAddLinkPreviews);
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

TDChatAdministratorRights *TGGroupsAdministratorRightsOf(TDChatMemberStatus *status) {
	if (status.kind == TDChatMemberStatusKindChatMemberStatusCreator)
		return [[TDChatAdministratorRights alloc] initWithCanManageChat:YES canChangeInfo:YES canPostMessages:YES
			canEditMessages:YES canDeleteMessages:YES canInviteUsers:YES canRestrictMembers:YES canPinMessages:YES
			canManageTopics:YES canPromoteMembers:YES canManageVideoChats:YES canPostStories:YES canEditStories:YES
			canDeleteStories:YES canManageDirectMessages:YES canManageTags:YES canSendWelcomeMessages:NO
			isAnonymous:((TDChatMemberStatusCreator *)status).isAnonymous];
	if (status.kind == TDChatMemberStatusKindChatMemberStatusAdministrator)
		return ((TDChatMemberStatusAdministrator *)status).rights;
	return [[TDChatAdministratorRights alloc] initWithCanManageChat:NO canChangeInfo:NO canPostMessages:NO
		canEditMessages:NO canDeleteMessages:NO canInviteUsers:NO canRestrictMembers:NO canPinMessages:NO
		canManageTopics:NO canPromoteMembers:NO canManageVideoChats:NO canPostStories:NO canEditStories:NO
		canDeleteStories:NO canManageDirectMessages:NO canManageTags:NO canSendWelcomeMessages:NO isAnonymous:NO];
}

BOOL TGGroupsCanBeEdited(TDChatMemberStatus *status) {
	return status.kind == TDChatMemberStatusKindChatMemberStatusAdministrator && ((TDChatMemberStatusAdministrator *)status).canBeEdited;
}

TGGroupMemberStatus TGGroupsMemberStatusOf(TDChatMemberStatus *status) {
	switch (status.kind) {
		case TDChatMemberStatusKindChatMemberStatusCreator:
			return TGGroupMemberStatusCreator;
		case TDChatMemberStatusKindChatMemberStatusAdministrator:
			return TGGroupMemberStatusAdministrator;
		case TDChatMemberStatusKindChatMemberStatusMember:
			return TGGroupMemberStatusMember;
		case TDChatMemberStatusKindChatMemberStatusRestricted:
			return TGGroupMemberStatusRestricted;
		case TDChatMemberStatusKindChatMemberStatusBanned:
			return TGGroupMemberStatusBanned;
		case TDChatMemberStatusKindChatMemberStatusLeft:
		case TDChatMemberStatusKindUnknown:
			return TGGroupMemberStatusLeft;
	}
}

NSString *TGGroupsStatusName(TDChatMemberStatus *status) {
	switch (TGGroupsMemberStatusOf(status)) {
		case TGGroupMemberStatusCreator:
			return @"creator";
		case TGGroupMemberStatusAdministrator:
			return @"administrator";
		case TGGroupMemberStatusMember:
			return @"member";
		case TGGroupMemberStatusRestricted:
			return @"restricted";
		case TGGroupMemberStatusBanned:
			return @"banned";
		case TGGroupMemberStatusLeft:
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

NSString *TGMentionCandidateName(TDUser *user) {
	NSString *displayName = [[NSString stringWithFormat:@"%@ %@", user.firstName ?: @"", user.lastName ?: @""]
		stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
	return displayName.length ? displayName : TGMentionCandidateUsername(user);
}

NSString *TGMentionCandidateUsername(TDUser *user) {
	return user.usernames.activeUsernames.firstObject ?: @"";
}
