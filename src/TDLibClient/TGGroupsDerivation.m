#import "TGGroupsDerivation.h"
#import "TGFlattenGroups.h"
#import "TDChat.h"
#import "TDVideoChat.h"
#import "TDBasicGroup.h"
#import "TDBasicGroupFullInfo.h"
#import "TDSupergroup.h"
#import "TDSupergroupFullInfo.h"
#import "TDChatInviteLink.h"
#import "TDChatMemberStatus.h"
#import "TDChatPermissions.h"
#import "TDChatAdministratorRights.h"
#import "TDUsernames.h"
#import "TDRestrictionInfo.h"
#import "TDProfileTab.h"
#import "TDMessageSender.h"
#import "TDMessageSenderUser.h"
#import "TDMessageSenderChat.h"
#import "TDChatMemberStatusRestricted.h"
#import "TDChatMemberStatusBanned.h"
#import "TDSupergroupMembersFilterAdministrators.h"
#import "TDSupergroupMembersFilterRestricted.h"
#import "TDSupergroupMembersFilterBanned.h"
#import "TDSupergroupMembersFilterBots.h"
#import "TDSupergroupMembersFilterContacts.h"
#import "TDSupergroupMembersFilterSearch.h"
#import "TDSupergroupMembersFilterRecent.h"
#import "TDChatMembersFilterAdministrators.h"
#import "TDChatMembersFilterRestricted.h"
#import "TDChatMembersFilterBanned.h"
#import "TDChatMembersFilterBots.h"
#import "TDChatMembersFilterContacts.h"
#import "TDChatMembersFilterMembers.h"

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
			@"permissions" : restricted.permissions.rawJSON ?: @{},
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
	return [TDChatPermissions objectWithJSON:TGBuildFlags(flags ?: @{}, TGPermissionKeys(), @"chatPermissions")];
}

TDChatAdministratorRights *TGGroupsAdministratorRights(NSDictionary *flags) {
	return [TDChatAdministratorRights objectWithJSON:TGBuildFlags(flags ?: @{}, TGAdminRightKeys(),
		@"chatAdministratorRights")];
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
		@"myStatus" : TGStatusName(group.status.typeName),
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
		@"myStatus" : TGStatusName(group.status.typeName),
		@"canBeEdited" : @NO,
		@"upgradedFromBasicGroup" : @(full.upgradedFromBasicGroupId),
		@"unrestrictBoostCount" : @(full.unrestrictBoostCount),
		@"hasRestrictedSendPermissions" : @(TGGroupsChatPermissionsRestricted(chat.permissions)),
		@"hasAutomaticTranslation" : @(group.hasAutomaticTranslation),
		@"mainProfileTab" : TGGroupProfileTabName(full.mainProfileTab.typeName),
		@"activeUsernames" : group.usernames.activeUsernames ?: @[],
		@"disabledUsernames" : group.usernames.disabledUsernames ?: @[],
		@"editableUsername" : group.usernames.editableUsername ?: @"",
		@"videoChatGroupCallId" : @(chat.videoChat.groupCallId),
		@"videoChatHasParticipants" : @(chat.videoChat.hasParticipants),
		@"restrictionReason" : group.restrictionInfo.restrictionReason ?: @"",
	};
}
