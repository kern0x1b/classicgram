#import "TGFlattenGroups.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDChatMemberStatus.h"
#import "TGFlattenValues.h"

static NSString *TGString(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

NSString *TGGroupProfileTabName(NSString *type) {
	if (![type hasPrefix:@"profileTab"] || TGFlattenLength(type) <= 10)
		return @"";
	return [[type substringFromIndex:10] lowercaseString];
}

NSArray *TGPermissionKeys(void) {
	static NSArray *keys = nil;
	if (!keys)
		keys = @[ @"can_send_basic_messages", @"can_send_audios", @"can_send_documents",
			@"can_send_photos", @"can_send_videos", @"can_send_video_notes",
			@"can_send_voice_notes", @"can_send_polls", @"can_send_other_messages",
			@"can_add_link_previews", @"can_react_to_messages", @"can_edit_tag",
			@"can_change_info", @"can_invite_users", @"can_pin_messages",
			@"can_create_topics" ];
	return keys;
}

NSArray *TGAdminRightKeys(void) {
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

NSDictionary *TGBuildFlags(NSDictionary *source, NSArray *keys, NSString *type) {
	NSMutableDictionary *out = [NSMutableDictionary dictionaryWithCapacity:[TGFlattenCollectionOf(keys) count] + 1];
	out[@"@type"] = type;
	for (NSString *key in TGFlattenCollectionOf(keys))
		out[key] = TGFlattenBool(source[key]) ? @YES : @NO;
	return out;
}

NSDictionary *TGReadFlags(NSDictionary *source, NSArray *keys) {
	NSMutableDictionary *out = [NSMutableDictionary dictionaryWithCapacity:[TGFlattenCollectionOf(keys) count]];
	for (NSString *key in TGFlattenCollectionOf(keys))
		out[key] = TGFlattenBool(source[key]) ? @YES : @NO;
	return out;
}

NSString *TGStatusName(NSString *type) {
	switch (TDChatMemberStatusKindForTypeName(type)) {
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
	NSString *title = TGFlattenLength(TGString(key)) ? titles[key] : nil;
	return title ?: (TGFlattenLength(TGString(key)) ? key : @"");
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
	NSString *title = TGFlattenLength(TGString(key)) ? titles[key] : nil;
	return title ?: (TGFlattenLength(TGString(key)) ? key : @"");
}

NSDictionary *TGMentionCandidate(int64_t userId, NSString *username, NSString *firstName,
	NSString *lastName, NSString *fallbackName) {
	NSString *displayName = [[NSString stringWithFormat:@"%@ %@",
			TGString(firstName), TGString(lastName)]
		stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
	if (!TGFlattenLength(displayName))
		displayName = TGString(fallbackName);
	if (!TGFlattenLength(displayName))
		displayName = TGString(username);
	return @{
		@"id" : @(userId),
		@"username" : TGString(username),
		@"name" : displayName,
	};
}
