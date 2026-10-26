#import "TGFlattenGroups.h"
#import "TGLocalization.h"
#import "TDChatMemberStatus.h"
#import "TDMessageSender.h"
#import "TGFlattenValues.h"

static NSDictionary *TGDict(id value) {
	return [value isKindOfClass:[NSDictionary class]] ? value : nil;
}

static NSString *TGString(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

NSString *TGGroupProfileTabName(id tab) {
	NSString *type = TGString(TGFlattenDictOf(TGDict(tab))[@"@type"]);
	if (![type hasPrefix:@"profileTab"] || TGFlattenLength(type) <= 10)
		return @"";
	return [[type substringFromIndex:10] lowercaseString];
}

NSDictionary *TGUserSender(int64_t userId) {
	return @{@"@type" : @"messageSenderUser",
		@"user_id" : @(userId)};
}

NSDictionary *TGFlattenMemberIdentity(NSDictionary *memberId) {
	BOOL isChat = TDMessageSenderKindForTypeName(TGString(TGFlattenDictOf(TGDict(memberId))[@"@type"])) == TDMessageSenderKindMessageSenderChat;
	int64_t userId = isChat ? 0 : TGFlattenLongLong(TGFlattenDictOf(TGDict(memberId))[@"user_id"]);
	int64_t chatId = isChat ? TGFlattenLongLong(TGFlattenDictOf(TGDict(memberId))[@"chat_id"]) : 0;
	return @{
		@"isChat" : @(isChat),
		@"userId" : @(userId),
		@"chatId" : @(chatId),
	};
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
		case TDChatMemberStatusKindUnknown:
		case TDChatMemberStatusKindChatMemberStatusLeft:
			break;
	}
	return @"left";
}

NSDictionary *TGFlattenMemberRestriction(id status) {
	NSString *type = TGString(TGFlattenDictOf(TGDict(status))[@"@type"]);
	switch (TDChatMemberStatusKindForTypeName(type)) {
		case TDChatMemberStatusKindChatMemberStatusRestricted:
			return @{
				@"usesChatDefaults" : @NO,
				@"isRestricted" : @YES,
				@"untilDate" : @(TGFlattenInteger(TGFlattenDictOf(TGDict(status))[@"restricted_until_date"])),
				@"permissions" : TGDict(TGFlattenDictOf(TGDict(status))[@"permissions"]) ?: @{},
			};
		case TDChatMemberStatusKindChatMemberStatusBanned:
			return @{
				@"usesChatDefaults" : @NO,
				@"isRestricted" : @YES,
				@"untilDate" : @(TGFlattenInteger(TGFlattenDictOf(TGDict(status))[@"banned_until_date"])),
				@"permissions" : @{},
			};
		case TDChatMemberStatusKindUnknown:
		case TDChatMemberStatusKindChatMemberStatusCreator:
		case TDChatMemberStatusKindChatMemberStatusAdministrator:
		case TDChatMemberStatusKindChatMemberStatusMember:
		case TDChatMemberStatusKindChatMemberStatusLeft:
			break;
	}
	return @{
		@"usesChatDefaults" : @YES,
		@"isRestricted" : @NO,
		@"untilDate" : @0,
		@"permissions" : @{},
	};
}

NSDictionary *TGSupergroupFilter(NSString *filter, NSString *query) {
	NSString *text = query ?: @"";
	if ([TGFlattenStringOf(filter) isEqualToString:@"administrators"])
		return @{@"@type" : @"supergroupMembersFilterAdministrators"};
	if ([TGFlattenStringOf(filter) isEqualToString:@"restricted"])
		return @{@"@type" : @"supergroupMembersFilterRestricted", @"query" : text};
	if ([TGFlattenStringOf(filter) isEqualToString:@"banned"])
		return @{@"@type" : @"supergroupMembersFilterBanned", @"query" : text};
	if ([TGFlattenStringOf(filter) isEqualToString:@"bots"])
		return @{@"@type" : @"supergroupMembersFilterBots"};
	if ([TGFlattenStringOf(filter) isEqualToString:@"contacts"])
		return @{@"@type" : @"supergroupMembersFilterContacts", @"query" : text};
	if (TGFlattenLength(text))
		return @{@"@type" : @"supergroupMembersFilterSearch", @"query" : text};
	return @{@"@type" : @"supergroupMembersFilterRecent"};
}

NSDictionary *TGChatMembersFilter(NSString *filter) {
	if ([TGFlattenStringOf(filter) isEqualToString:@"administrators"])
		return @{@"@type" : @"chatMembersFilterAdministrators"};
	if ([TGFlattenStringOf(filter) isEqualToString:@"restricted"])
		return @{@"@type" : @"chatMembersFilterRestricted"};
	if ([TGFlattenStringOf(filter) isEqualToString:@"banned"])
		return @{@"@type" : @"chatMembersFilterBanned"};
	if ([TGFlattenStringOf(filter) isEqualToString:@"bots"])
		return @{@"@type" : @"chatMembersFilterBots"};
	if ([TGFlattenStringOf(filter) isEqualToString:@"contacts"])
		return @{@"@type" : @"chatMembersFilterContacts"};
	return @{@"@type" : @"chatMembersFilterMembers"};
}

NSDictionary *TGFlattenInviteLink(NSDictionary *link) {
	if (!TGDict(link) || ![TGFlattenStringOf(TGString(TGFlattenDictOf(link)[@"@type"])) isEqualToString:@"chatInviteLink"])
		return nil;
	return @{
		@"link" : TGString(TGFlattenDictOf(link)[@"invite_link"]),
		@"name" : TGString(TGFlattenDictOf(link)[@"name"]),
		@"creatorUserId" : TGFlattenDictOf(link)[@"creator_user_id"] ?: @(0),
		@"date" : TGFlattenDictOf(link)[@"date"] ?: @(0),
		@"expirationDate" : TGFlattenDictOf(link)[@"expiration_date"] ?: @(0),
		@"memberLimit" : TGFlattenDictOf(link)[@"member_limit"] ?: @(0),
		@"memberCount" : TGFlattenDictOf(link)[@"member_count"] ?: @(0),
		@"pendingJoinRequestCount" : TGFlattenDictOf(link)[@"pending_join_request_count"] ?: @(0),
		@"createsJoinRequest" : @(TGFlattenBool(TGFlattenDictOf(link)[@"creates_join_request"])),
		@"isPrimary" : @(TGFlattenBool(TGFlattenDictOf(link)[@"is_primary"])),
		@"isRevoked" : @(TGFlattenBool(TGFlattenDictOf(link)[@"is_revoked"])),
	};
}

NSString *TGTitleForAdministratorRightKey(NSString *key) {
	static NSDictionary *titles = nil;
	if (!titles)
		titles = @{
			@"can_manage_chat" : TGL(@"GroupRights.ManageGroup", @"Manage Group"),
			@"can_change_info" : TGL(@"GroupRights.ChangeInfo", @"Change Info"),
			@"can_post_messages" : TGL(@"GroupRights.PostMessages", @"Post Messages"),
			@"can_edit_messages" : TGL(@"GroupRights.EditMessages", @"Edit Messages"),
			@"can_delete_messages" : TGL(@"GroupRights.DeleteMessages", @"Delete Messages"),
			@"can_invite_users" : TGL(@"GroupRights.AddUsers", @"Add Users"),
			@"can_restrict_members" : TGL(@"GroupRights.BanUsers", @"Ban Users"),
			@"can_pin_messages" : TGL(@"GroupRights.PinMessages", @"Pin Messages"),
			@"can_manage_topics" : TGL(@"GroupRights.ManageTopics", @"Manage Topics"),
			@"can_promote_members" : TGL(@"GroupRights.AddNewAdmins", @"Add New Admins"),
			@"can_manage_video_chats" : TGL(@"GroupRights.ManageVoiceChats", @"Manage Voice Chats"),
			@"can_post_stories" : TGL(@"GroupRights.PostStories", @"Post Stories"),
			@"can_edit_stories" : TGL(@"GroupRights.EditStories", @"Edit Stories"),
			@"can_delete_stories" : TGL(@"GroupRights.DeleteStories", @"Delete Stories"),
			@"can_manage_direct_messages" : TGL(@"GroupRights.ManageDirectMessages", @"Manage Direct Messages"),
			@"can_manage_tags" : TGL(@"GroupRights.ManageTags", @"Manage Tags"),
			@"is_anonymous" : TGL(@"GroupRights.RemainAnonymous", @"Remain Anonymous"),
		};
	NSString *title = TGFlattenLength(TGString(key)) ? titles[key] : nil;
	return title ?: (TGFlattenLength(TGString(key)) ? key : @"");
}

NSString *TGTitleForMemberPermissionKey(NSString *key) {
	static NSDictionary *titles = nil;
	if (!titles)
		titles = @{
			@"can_send_basic_messages" : TGL(@"GroupRights.SendMessages", @"Send Messages"),
			@"can_send_audios" : TGL(@"GroupRights.SendMusic", @"Send Music"),
			@"can_send_documents" : TGL(@"GroupRights.SendFiles", @"Send Files"),
			@"can_send_photos" : TGL(@"GroupRights.SendPhotos", @"Send Photos"),
			@"can_send_videos" : TGL(@"GroupRights.SendVideos", @"Send Videos"),
			@"can_send_video_notes" : TGL(@"GroupRights.SendVideoMessages", @"Send Video Messages"),
			@"can_send_voice_notes" : TGL(@"GroupRights.SendVoiceMessages", @"Send Voice Messages"),
			@"can_send_polls" : TGL(@"GroupRights.SendPolls", @"Send Polls"),
			@"can_send_other_messages" : TGL(@"GroupRights.SendStickersAndGifs", @"Send Stickers & GIFs"),
			@"can_add_link_previews" : TGL(@"GroupRights.EmbedLinks", @"Embed Links"),
			@"can_react_to_messages" : TGL(@"GroupRights.AddReactions", @"Add Reactions"),
			@"can_edit_tag" : TGL(@"GroupRights.EditTags", @"Edit Tags"),
			@"can_change_info" : TGL(@"GroupRights.ChangeInfo", @"Change Info"),
			@"can_invite_users" : TGL(@"GroupRights.AddUsers", @"Add Users"),
			@"can_pin_messages" : TGL(@"GroupRights.PinMessages", @"Pin Messages"),
			@"can_create_topics" : TGL(@"GroupRights.CreateTopics", @"Create Topics"),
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
