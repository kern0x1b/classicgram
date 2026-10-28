#import "TGFlattenChatManagement.h"
#import "TDBasicGroupFullInfo.h"
#import "TDChat.h"
#import "TDChatAdministrator.h"
#import "TDChatAdministratorRights.h"
#import "TDChatInviteLink.h"
#import "TDChatInviteLinkInfo.h"
#import "TDChatInviteLinkMember.h"
#import "TDChatJoinRequest.h"
#import "TDChatJoinRequestsInfo.h"
#import "TDChatMemberStatus.h"
#import "TDChatPermissions.h"
#import "TDChatPhotoInfo.h"
#import "TDChatType.h"
#import "TDChatTypeSupergroup.h"
#import "TDFile.h"
#import "TDInviteLinkChatType.h"
#import "TDStarSubscriptionPricing.h"
#import "TDSupergroup.h"
#import "TDSupergroupFullInfo.h"
#import "TDUsernames.h"
#import "TDChatAdministratorRights.h"
#import "TDChatEventAction.h"
#import "TDChatEventForumTopicCreated.h"
#import "TDChatEventForumTopicDeleted.h"
#import "TDChatEventForumTopicEdited.h"
#import "TDChatEventForumTopicPinned.h"
#import "TDChatEventForumTopicToggleIsClosed.h"
#import "TDChatEventForumTopicToggleIsHidden.h"
#import "TDChatEventMemberInvited.h"
#import "TDChatEventMemberPromoted.h"
#import "TDChatEventMemberRestricted.h"
#import "TDChatEventMemberSubscriptionExtended.h"
#import "TDChatEventMemberTagChanged.h"
#import "TDChatEventMessageDeleted.h"
#import "TDChatEventMessageEdited.h"
#import "TDChatEventMessagePinned.h"
#import "TDChatEventMessageUnpinned.h"
#import "TDChatEventPermissionsChanged.h"
#import "TDChatEventPollStopped.h"
#import "TDChatEventSlowModeDelayChanged.h"
#import "TDChatEventTitleChanged.h"
#import "TDChatEventBackgroundChanged.h"
#import "TDChatEventEmojiStatusChanged.h"
#import "TDChatEventCustomEmojiStickerSetChanged.h"
#import "TDChatEventVideoChatParticipantIsMutedToggled.h"
#import "TDChatEventVideoChatParticipantVolumeLevelChanged.h"
#import "TDChatMemberStatusAdministrator.h"
#import "TDChatMemberStatusBanned.h"
#import "TDChatMemberStatusMember.h"
#import "TDChatMemberStatusRestricted.h"
#import "TDForumTopicInfo.h"
#import "TDMessage.h"
#import "TDMessageSender.h"
#import "TDMessageSenderUser.h"
#import "TGDateUtils.h"
#import "TGFlattenForums.h"
#import "TGStrings.h"
#import "TGLocalization.h"
#import <math.h>

NSString *TGCMStatusName(TDChatMemberStatus *status) {
	if (status.kind == TDChatMemberStatusKindChatMemberStatusCreator)
		return @"creator";
	if (status.kind == TDChatMemberStatusKindChatMemberStatusAdministrator)
		return @"administrator";
	return @"member";
}

NSDictionary *TGCMFlatRights(TDChatAdministratorRights *rights, BOOL isOwner,
	BOOL isAdministrator, BOOL isAnonymous, NSString *customTitle) {
	return @{
		@"canManageChat" : @(isOwner || rights.canManageChat),
		@"canChangeInfo" : @(isOwner || rights.canChangeInfo),
		@"canPostMessages" : @(isOwner || rights.canPostMessages),
		@"canEditMessages" : @(isOwner || rights.canEditMessages),
		@"canDeleteMessages" : @(isOwner || rights.canDeleteMessages),
		@"canInviteUsers" : @(isOwner || rights.canInviteUsers),
		@"canRestrictMembers" : @(isOwner || rights.canRestrictMembers),
		@"canPinMessages" : @(isOwner || rights.canPinMessages),
		@"canManageTopics" : @(isOwner || rights.canManageTopics),
		@"canPromoteMembers" : @(isOwner || rights.canPromoteMembers),
		@"canManageVideoChats" : @(isOwner || rights.canManageVideoChats),
		@"canPostStories" : @(isOwner || rights.canPostStories),
		@"canEditStories" : @(isOwner || rights.canEditStories),
		@"canDeleteStories" : @(isOwner || rights.canDeleteStories),
		@"canManageDirectMessages" : @(isOwner || rights.canManageDirectMessages),
		@"canManageTags" : @(isOwner || rights.canManageTags),
		@"isAnonymous" : @(isOwner ? isAnonymous : rights.isAnonymous),
		@"isOwner" : @(isOwner),
		@"isAdministrator" : @(isOwner || isAdministrator),
		@"isMember" : @(isOwner || isAdministrator),
		@"customTitle" : customTitle ?: @"",
	};
}

NSDictionary *TGCMFlatPermissions(TDChatPermissions *permissions) {
	return @{
		@"sendMessages" : @(permissions.canSendBasicMessages),
		@"sendAudios" : @(permissions.canSendAudios),
		@"sendDocuments" : @(permissions.canSendDocuments),
		@"sendPhotos" : @(permissions.canSendPhotos),
		@"sendVideos" : @(permissions.canSendVideos),
		@"sendVideoNotes" : @(permissions.canSendVideoNotes),
		@"sendVoiceNotes" : @(permissions.canSendVoiceNotes),
		@"sendPolls" : @(permissions.canSendPolls),
		@"sendOther" : @(permissions.canSendOtherMessages),
		@"addLinkPreviews" : @(permissions.canAddLinkPreviews),
		@"reactToMessages" : @(permissions.canReactToMessages),
		@"editTag" : @(permissions.canEditTag),
		@"changeInfo" : @(permissions.canChangeInfo),
		@"inviteUsers" : @(permissions.canInviteUsers),
		@"pinMessages" : @(permissions.canPinMessages),
		@"createTopics" : @(permissions.canCreateTopics),
	};
}

NSDictionary *TGCMFlatComposerPermissions(TDChatPermissions *memberPermissions,
	BOOL isAdminOrOwner, BOOL isMember, NSInteger slowModeDelay, double slowModeSecondsRemaining) {
	NSInteger delay = isAdminOrOwner ? 0 : MAX((NSInteger)0, slowModeDelay);
	NSInteger secondsRemaining = isAdminOrOwner ? 0 : MAX((NSInteger)0, (NSInteger)ceil(slowModeSecondsRemaining));
	return @{
		@"canSendPhotos" : @(isAdminOrOwner || memberPermissions.canSendPhotos),
		@"canSendVideos" : @(isAdminOrOwner || memberPermissions.canSendVideos),
		@"canSendVideoNotes" : @(isAdminOrOwner || memberPermissions.canSendVideoNotes),
		@"canSendVoiceNotes" : @(isAdminOrOwner || memberPermissions.canSendVoiceNotes),
		@"canSendAudios" : @(isAdminOrOwner || memberPermissions.canSendAudios),
		@"canSendDocuments" : @(isAdminOrOwner || memberPermissions.canSendDocuments),
		@"canSendPolls" : @(isAdminOrOwner || memberPermissions.canSendPolls),
		@"canSendOtherMessages" : @(isAdminOrOwner || memberPermissions.canSendOtherMessages),
		@"slowModeDelay" : @(delay),
		@"slowModeSecondsRemaining" : @(secondsRemaining),
		@"isMember" : @(isAdminOrOwner || isMember),
	};
}

NSDictionary *TGCMManagementInfo(TDChat *chat, TDSupergroup *supergroup,
	TDSupergroupFullInfo *supergroupFull, TDBasicGroupFullInfo *basicGroupFull) {
	BOOL isBasicGroup = chat.type.kind == TDChatTypeKindChatTypeBasicGroup;
	BOOL isSupergroup = chat.type.kind == TDChatTypeKindChatTypeSupergroup;
	NSString *description = isBasicGroup ? basicGroupFull.descriptionValue : supergroupFull.descriptionValue;
	TDChatInviteLink *link = isBasicGroup ? basicGroupFull.inviteLink : supergroupFull.inviteLink;
	int64_t supergroupId = isSupergroup ? ((TDChatTypeSupergroup *)chat.type).supergroupId : 0;
	return @{
		@"isChannel" : @(supergroup.isChannel),
		@"isSupergroup" : @(isSupergroup),
		@"isBasicGroup" : @(isBasicGroup),
		@"supergroupId" : @(supergroupId),
		@"title" : chat.title ?: @"",
		@"description" : description ?: @"",
		@"username" : supergroup.usernames.activeUsernames.firstObject ?: @"",
		@"inviteLink" : link.inviteLink ?: @"",
		@"members" : @(supergroupFull.memberCount),
		@"admins" : @(supergroupFull.administratorCount),
		@"restricted" : @(supergroupFull.restrictedCount),
		@"banned" : @(supergroupFull.bannedCount),
		@"slowModeDelay" : @(supergroupFull.slowModeDelay),
		@"isAllHistoryAvailable" : @(isBasicGroup || supergroupFull.isAllHistoryAvailable),
		@"hasHiddenMembers" : @(supergroupFull.hasHiddenMembers),
		@"canHideMembers" : @(isBasicGroup ? basicGroupFull.canHideMembers : supergroupFull.canHideMembers),
		@"hasAntiSpam" : @(supergroupFull.hasAggressiveAntiSpamEnabled),
		@"canToggleAntiSpam" : @(isBasicGroup ? basicGroupFull.canToggleAggressiveAntiSpam
			: supergroupFull.canToggleAggressiveAntiSpam),
		@"hasProtectedContent" : @(chat.hasProtectedContent),
		@"signMessages" : @(supergroup.signMessages),
		@"showMessageSender" : @(supergroup.showMessageSender),
		@"joinByRequest" : @(supergroup.joinByRequest),
		@"joinToSendMessages" : @(supergroup.joinToSendMessages),
		@"isForum" : @(supergroup.isForum),
		@"pendingJoinRequests" : @(chat.pendingJoinRequests.totalCount),
	};
}

NSDictionary * _Nullable TGCMFlatInviteLink(TDChatInviteLink *link) {
	if (!link)
		return nil;
	NSMutableDictionary *out = [@{
		@"link" : link.inviteLink ?: @"",
		@"name" : link.name ?: @"",
		@"creatorId" : @(link.creatorUserId),
		@"date" : @(link.date),
		@"editDate" : @(link.editDate),
		@"expirationDate" : @(link.expirationDate),
		@"memberLimit" : @(link.memberLimit),
		@"memberCount" : @(link.memberCount),
		@"pendingRequests" : @(link.pendingJoinRequestCount),
		@"requiresApproval" : @(link.createsJoinRequest),
		@"isPrimary" : @(link.isPrimary),
		@"isRevoked" : @(link.isRevoked),
	} mutableCopy];
	if (link.subscriptionPricing) {
		out[@"subscriptionStarCount"] = @(link.subscriptionPricing.starCount);
		out[@"subscriptionPeriod"] = @(link.subscriptionPricing.period);
	}
	return out;
}

NSDictionary *TGCMFlatAdministrator(TDChatAdministrator *administrator, NSString *name) {
	return @{
		@"userId" : @(administrator.userId),
		@"name" : name ?: @"",
		@"customTitle" : administrator.customTitle ?: @"",
		@"isOwner" : @(administrator.isOwner),
		@"canBeEdited" : @(administrator.canBeEdited),
	};
}

NSDictionary *TGCMFlatJoinRequest(TDChatJoinRequest *request, NSString *name) {
	return @{
		@"userId" : @(request.userId),
		@"name" : name ?: @"",
		@"bio" : request.bio ?: @"",
		@"date" : @(request.date),
	};
}

NSDictionary *TGCMFlatInviteLinkMember(TDChatInviteLinkMember *member, NSString *name) {
	return @{
		@"userId" : @(member.userId),
		@"name" : name ?: @"",
		@"date" : @(member.joinedChatDate),
		@"approverId" : @(member.approverUserId),
	};
}

NSDictionary *TGCMFlatInviteLinkPreview(TDChatInviteLinkInfo *info) {
	NSMutableDictionary *out = [@{
		@"chatId" : @(info.chatId),
		@"title" : info.title ?: @"",
		@"description" : info.descriptionValue ?: @"",
		@"memberCount" : @(info.memberCount),
		@"requiresApproval" : @(info.createsJoinRequest),
		@"isPublic" : @(info.isPublic),
		@"isChannel" : @(info.type.kind == TDInviteLinkChatTypeKindInviteLinkChatTypeChannel),
	} mutableCopy];
	if (info.photo.small)
		out[@"photoFileId"] = @(info.photo.small.identifier);
	return out;
}

NSDictionary *TGCMFlatInactiveChat(TDChat *chat, TDSupergroup *supergroup) {
	return @{
		@"id" : @(chat.identifier),
		@"title" : chat.title ?: @"",
		@"supergroupId" : @(supergroup.identifier),
		@"isChannel" : @(supergroup.isChannel),
		@"lastActivityDate" : @(chat.lastMessage.date),
		@"memberCount" : @(supergroup.memberCount),
	};
}

int64_t TGCMSenderUserId(TDMessageSender *sender) {
	if (sender.kind == TDMessageSenderKindMessageSenderUser)
		return ((TDMessageSenderUser *)sender).userId;
	return 0;
}

NSString *TGCMEventActionName(TDChatEventAction *action) {
	NSString *name = action.typeName ?: @"";
	if ([name hasPrefix:@"chatEvent"])
		name = [name substringFromIndex:9];
	return name;
}

TDMessage *TGCMEventMessage(TDChatEventAction *action) {
	switch (action.kind) {
		case TDChatEventActionKindChatEventMessageDeleted:
			return ((TDChatEventMessageDeleted *)action).message;
		case TDChatEventActionKindChatEventMessagePinned:
			return ((TDChatEventMessagePinned *)action).message;
		case TDChatEventActionKindChatEventMessageUnpinned:
			return ((TDChatEventMessageUnpinned *)action).message;
		case TDChatEventActionKindChatEventPollStopped:
			return ((TDChatEventPollStopped *)action).message;
		case TDChatEventActionKindChatEventMessageEdited:
			return ((TDChatEventMessageEdited *)action).tdNewMessage;
		default:
			return nil;
	}
}

BOOL TGCMEventCanReportNotSpam(TDChatEventAction *action) {
	if (action.kind == TDChatEventActionKindChatEventMessageDeleted)
		return ((TDChatEventMessageDeleted *)action).canReportAntiSpamFalsePositive;
	return NO;
}

int64_t TGCMEventTargetUserId(TDChatEventAction *action) {
	switch (action.kind) {
		case TDChatEventActionKindChatEventMemberInvited:
			return ((TDChatEventMemberInvited *)action).userId;
		case TDChatEventActionKindChatEventMemberPromoted:
			return ((TDChatEventMemberPromoted *)action).userId;
		case TDChatEventActionKindChatEventMemberTagChanged:
			return ((TDChatEventMemberTagChanged *)action).userId;
		case TDChatEventActionKindChatEventMemberRestricted:
			return TGCMSenderUserId(((TDChatEventMemberRestricted *)action).memberId);
		case TDChatEventActionKindChatEventVideoChatParticipantIsMutedToggled:
			return TGCMSenderUserId(((TDChatEventVideoChatParticipantIsMutedToggled *)action).participantId);
		case TDChatEventActionKindChatEventVideoChatParticipantVolumeLevelChanged:
			return TGCMSenderUserId(((TDChatEventVideoChatParticipantVolumeLevelChanged *)action).participantId);
		default:
			return 0;
	}
}

static NSInteger TGCMRightsDiffCount(NSDictionary *before, NSDictionary *after) {
	NSInteger count = 0;
	for (NSString *key in before)
		if (![before[key] isEqual:after[key]])
			count++;
	return count;
}

static NSInteger TGCMAdminRightsDiffCount(TDChatAdministratorRights *oldRights, TDChatAdministratorRights *newRights) {
	return TGCMRightsDiffCount(TGCMFlatRights(oldRights, NO, YES, NO, @""),
		TGCMFlatRights(newRights, NO, YES, NO, @""));
}

static NSInteger TGCMPermissionsDiffCount(TDChatPermissions *oldPermissions, TDChatPermissions *newPermissions) {
	return TGCMRightsDiffCount(TGCMFlatPermissions(oldPermissions), TGCMFlatPermissions(newPermissions));
}

static NSString *TGCMFillActorAndTarget(NSString *pattern, NSString *actor, NSString *target) {
	NSString *filled = [pattern stringByReplacingOccurrencesOfString:@"{actor}" withString:actor ?: @""];
	return [filled stringByReplacingOccurrencesOfString:@"{target}" withString:target ?: @""];
}

static NSString *TGCMMemberPromotedText(TDChatEventMemberPromoted *event, NSString *who, NSString *targetName) {
	TDChatMemberStatusAdministrator *oldStatus = (TDChatMemberStatusAdministrator *)event.oldStatus;
	TDChatMemberStatusAdministrator *newStatus = (TDChatMemberStatusAdministrator *)event.tdNewStatus;
	BOOL wasAdmin = event.oldStatus.kind == TDChatMemberStatusKindChatMemberStatusAdministrator;
	BOOL isAdmin = event.tdNewStatus.kind == TDChatMemberStatusKindChatMemberStatusAdministrator;
	if (isAdmin && !wasAdmin)
		return TGStr_ChatEvents_PromotedToAdmin(who, targetName);
	if (wasAdmin && !isAdmin)
		return TGStr_ChatEvents_Demoted(who, targetName);
	if (isAdmin && wasAdmin) {
		NSInteger changed = TGCMAdminRightsDiffCount(oldStatus.rights, newStatus.rights);
		if (changed > 0)
			return TGCMFillActorAndTarget(TGStr_ChatEvents_AdjustedAdminRights(changed), who, targetName);
	}
	return TGStr_ChatEvents_ChangedAdminRights(who, targetName);
}

static NSString *TGCMMemberRestrictedText(TDChatEventMemberRestricted *event, NSString *who, NSString *targetName) {
	TDChatMemberStatus *oldStatus = event.oldStatus;
	TDChatMemberStatus *newStatus = event.tdNewStatus;
	BOOL wasBanned = oldStatus.kind == TDChatMemberStatusKindChatMemberStatusBanned;
	BOOL isBanned = newStatus.kind == TDChatMemberStatusKindChatMemberStatusBanned;
	BOOL wasRestricted = oldStatus.kind == TDChatMemberStatusKindChatMemberStatusRestricted;
	BOOL isRestricted = newStatus.kind == TDChatMemberStatusKindChatMemberStatusRestricted;
	if (isBanned && !wasBanned) {
		int32_t untilDate = ((TDChatMemberStatusBanned *)newStatus).bannedUntilDate;
		if (untilDate)
			return TGStr_ChatEvents_BannedUntil(who, targetName, [TGDateUtils stringForUntil:untilDate]);
		return TGStr_ChatEvents_Banned(who, targetName);
	}
	if (wasBanned && !isBanned)
		return TGStr_ChatEvents_Unbanned(who, targetName);
	if (isRestricted && !wasRestricted)
		return TGStr_ChatEvents_Restricted(who, targetName);
	if (wasRestricted && !isRestricted)
		return TGStr_ChatEvents_RemovedRestrictions(who, targetName);
	if (isRestricted && wasRestricted) {
		NSInteger changed = TGCMPermissionsDiffCount(((TDChatMemberStatusRestricted *)oldStatus).permissions,
			((TDChatMemberStatusRestricted *)newStatus).permissions);
		if (changed > 0)
			return TGCMFillActorAndTarget(TGStr_ChatEvents_ChangedRestrictions(changed), who, targetName);
	}
	return TGStr_ChatEvents_ChangedMembershipStatus(who, targetName);
}

NSString *TGCMEventText(TDChatEventAction *action, NSString *who, NSString *target) {
	NSString *targetName = target.length ? target : @"a member";
	switch (action.kind) {
		case TDChatEventActionKindChatEventMessageEdited: {
			TDChatEventMessageEdited *event = (TDChatEventMessageEdited *)action;
			NSString *oldText = TGForumsMessagePreview(event.oldMessage.rawJSON);
			NSString *newText = TGForumsMessagePreview(event.tdNewMessage.rawJSON);
			if (oldText.length && newText.length && ![oldText isEqualToString:newText])
				return TGStr_ChatEvents_EditedAMessageFromTo(who, oldText, newText);
			return TGStr_ChatEvents_EditedAMessage(who);
		}
		case TDChatEventActionKindChatEventMessageDeleted: {
			NSString *text = TGForumsMessagePreview(((TDChatEventMessageDeleted *)action).message.rawJSON);
			if (text.length)
				return TGStr_ChatEvents_DeletedAMessageWithText(who, text);
			return TGStr_ChatEvents_DeletedAMessage(who);
		}
		case TDChatEventActionKindChatEventMessagePinned:
			return TGStr_ChatEvents_PinnedAMessage(who);
		case TDChatEventActionKindChatEventMessageUnpinned:
			return TGStr_ChatEvents_UnpinnedAMessage(who);
		case TDChatEventActionKindChatEventPollStopped:
			return TGStr_ChatEvents_StoppedAPoll(who);
		case TDChatEventActionKindChatEventMemberJoined:
			return TGStr_ChatEvents_Joined(who);
		case TDChatEventActionKindChatEventMemberJoinedByInviteLink:
			return TGStr_ChatEvents_JoinedViaAnInviteLink(who);
		case TDChatEventActionKindChatEventMemberJoinedByRequest:
			return TGStr_ChatEvents_JoinedAfterApproval(who);
		case TDChatEventActionKindChatEventMemberLeft:
			return TGStr_ChatEvents_Left(who);
		case TDChatEventActionKindChatEventMemberInvited:
			return TGStr_ChatEvents_Invited(who, targetName);
		case TDChatEventActionKindChatEventMemberPromoted:
			return TGCMMemberPromotedText((TDChatEventMemberPromoted *)action, who, targetName);
		case TDChatEventActionKindChatEventMemberRestricted:
			return TGCMMemberRestrictedText((TDChatEventMemberRestricted *)action, who, targetName);
		case TDChatEventActionKindChatEventTitleChanged:
			return TGStr_ChatEvents_ChangedTheTitleTo(who, ((TDChatEventTitleChanged *)action).tdNewTitle ?: @"");
		case TDChatEventActionKindChatEventDescriptionChanged:
			return TGStr_ChatEvents_ChangedTheDescription(who);
		case TDChatEventActionKindChatEventPhotoChanged:
			return TGStr_ChatEvents_ChangedThePhoto(who);
		case TDChatEventActionKindChatEventUsernameChanged:
		case TDChatEventActionKindChatEventActiveUsernamesChanged:
			return TGStr_ChatEvents_ChangedThePublicLink(who);
		case TDChatEventActionKindChatEventPermissionsChanged: {
			TDChatEventPermissionsChanged *event = (TDChatEventPermissionsChanged *)action;
			NSInteger changed = TGCMPermissionsDiffCount(event.oldPermissions, event.tdNewPermissions);
			if (changed > 0)
				return TGStr_ChatEvents_ChangedThePermissionsCount(who, (long)changed);
			return TGStr_ChatEvents_ChangedThePermissions(who);
		}
		case TDChatEventActionKindChatEventSlowModeDelayChanged:
			return TGStr_ChatEvents_ChangedSlowModeToS(who,
				[@(((TDChatEventSlowModeDelayChanged *)action).tdNewSlowModeDelay) stringValue]);
		case TDChatEventActionKindChatEventInvitesToggled:
			return TGStr_ChatEvents_ChangedWhoMayInvite(who);
		case TDChatEventActionKindChatEventSignMessagesToggled:
			return TGStr_ChatEvents_ChangedSignatures(who);
		case TDChatEventActionKindChatEventIsAllHistoryAvailableToggled:
			return TGStr_ChatEvents_ChangedHistoryVisibility(who);
		case TDChatEventActionKindChatEventHasProtectedContentToggled:
			return TGStr_ChatEvents_ChangedContentProtection(who);
		case TDChatEventActionKindChatEventHasAggressiveAntiSpamEnabledToggled:
			return TGStr_ChatEvents_ChangedAntiSpam(who);
		case TDChatEventActionKindChatEventInviteLinkEdited:
			return TGStr_ChatEvents_EditedAnInviteLink(who);
		case TDChatEventActionKindChatEventInviteLinkRevoked:
			return TGStr_ChatEvents_RevokedAnInviteLink(who);
		case TDChatEventActionKindChatEventInviteLinkDeleted:
			return TGStr_ChatEvents_DeletedAnInviteLink(who);
		case TDChatEventActionKindChatEventLinkedChatChanged:
			return TGStr_ChatEvents_ChangedTheLinkedChat(who);
		case TDChatEventActionKindChatEventLocationChanged:
			return TGStr_ChatEvents_ChangedTheLocation(who);
		case TDChatEventActionKindChatEventStickerSetChanged:
			return TGStr_ChatEvents_ChangedTheStickerSet(who);
		case TDChatEventActionKindChatEventAvailableReactionsChanged:
			return TGStr_ChatEvents_ChangedTheReactions(who);
		case TDChatEventActionKindChatEventIsForumToggled:
			return TGStr_ChatEvents_ChangedTopics(who);
		case TDChatEventActionKindChatEventMessageAutoDeleteTimeChanged:
			return TGStr_ChatEvents_ChangedTheAutoDeleteTimer(who);
		case TDChatEventActionKindChatEventMemberTagChanged: {
			NSString *newTag = ((TDChatEventMemberTagChanged *)action).tdNewTag;
			if (newTag.length)
				return TGStr_ChatEvents_ChangedTagTo(who, targetName, newTag);
			return TGStr_ChatEvents_RemovedTag(who, targetName);
		}
		case TDChatEventActionKindChatEventMemberSubscriptionExtended: {
			TDChatMemberStatus *newStatus = ((TDChatEventMemberSubscriptionExtended *)action).tdNewStatus;
			int32_t untilDate = newStatus.kind == TDChatMemberStatusKindChatMemberStatusMember
				? ((TDChatMemberStatusMember *)newStatus).memberUntilDate : 0;
			if (untilDate)
				return TGStr_ChatEvents_ExtendedTheirSubscriptionUntil(who, [TGDateUtils stringForUntil:untilDate]);
			return TGStr_ChatEvents_ExtendedTheirSubscription(who);
		}
		case TDChatEventActionKindChatEventBackgroundChanged:
			return ((TDChatEventBackgroundChanged *)action).tdNewBackground
				? TGStr_ChatEvents_ChangedTheBackground(who) : TGStr_ChatEvents_RemovedTheBackground(who);
		case TDChatEventActionKindChatEventEmojiStatusChanged:
			return ((TDChatEventEmojiStatusChanged *)action).tdNewEmojiStatus
				? TGStr_ChatEvents_ChangedTheEmojiStatus(who) : TGStr_ChatEvents_RemovedTheEmojiStatus(who);
		case TDChatEventActionKindChatEventCustomEmojiStickerSetChanged:
			return ((TDChatEventCustomEmojiStickerSetChanged *)action).tdNewStickerSetId
				? TGStr_ChatEvents_ChangedTheCustomEmojiStickerSet(who)
				: TGStr_ChatEvents_RemovedTheCustomEmojiStickerSet(who);
		case TDChatEventActionKindChatEventAccentColorChanged:
			return TGStr_ChatEvents_ChangedTheAccentColor(who);
		case TDChatEventActionKindChatEventProfileAccentColorChanged:
			return TGStr_ChatEvents_ChangedTheProfileColor(who);
		case TDChatEventActionKindChatEventShowMessageSenderToggled:
			return TGStr_ChatEvents_ChangedMessageSenderVisibility(who);
		case TDChatEventActionKindChatEventAutomaticTranslationToggled:
			return TGStr_ChatEvents_ChangedAutomaticTranslation(who);
		case TDChatEventActionKindChatEventVideoChatCreated:
			return TGStr_ChatEvents_StartedAVoiceChat(who);
		case TDChatEventActionKindChatEventVideoChatEnded:
			return TGStr_ChatEvents_EndedTheVoiceChat(who);
		case TDChatEventActionKindChatEventVideoChatMuteNewParticipantsToggled:
			return TGStr_ChatEvents_ChangedNewParticipantMuting(who);
		case TDChatEventActionKindChatEventVideoChatParticipantIsMutedToggled:
			return ((TDChatEventVideoChatParticipantIsMutedToggled *)action).isMuted
				? TGStr_ChatEvents_MutedInTheVoiceChat(who, targetName)
				: TGStr_ChatEvents_UnmutedInTheVoiceChat(who, targetName);
		case TDChatEventActionKindChatEventVideoChatParticipantVolumeLevelChanged:
			return TGStr_ChatEvents_ChangedVolumeTo(who, targetName,
				(long)(((TDChatEventVideoChatParticipantVolumeLevelChanged *)action).volumeLevel / 100));
		case TDChatEventActionKindChatEventForumTopicCreated:
			return TGStr_ChatEvents_CreatedTheTopic(who,
				((TDChatEventForumTopicCreated *)action).topicInfo.name ?: @"");
		case TDChatEventActionKindChatEventForumTopicEdited: {
			TDChatEventForumTopicEdited *event = (TDChatEventForumTopicEdited *)action;
			NSString *oldName = event.oldTopicInfo.name ?: @"";
			NSString *newName = event.tdNewTopicInfo.name ?: @"";
			if (newName.length && ![newName isEqualToString:oldName])
				return TGStr_ChatEvents_RenamedTheTopicTo(who, oldName, newName);
			return TGStr_ChatEvents_EditedTheTopic(who, newName.length ? newName : oldName);
		}
		case TDChatEventActionKindChatEventForumTopicToggleIsClosed: {
			TDForumTopicInfo *topic = ((TDChatEventForumTopicToggleIsClosed *)action).topicInfo;
			return topic.isClosed ? TGStr_ChatEvents_ClosedTheTopic(who, topic.name ?: @"")
				: TGStr_ChatEvents_ReopenedTheTopic(who, topic.name ?: @"");
		}
		case TDChatEventActionKindChatEventForumTopicToggleIsHidden: {
			TDForumTopicInfo *topic = ((TDChatEventForumTopicToggleIsHidden *)action).topicInfo;
			return topic.isHidden ? TGStr_ChatEvents_HidTheTopic(who, topic.name ?: @"")
				: TGStr_ChatEvents_UnhidTheTopic(who, topic.name ?: @"");
		}
		case TDChatEventActionKindChatEventForumTopicDeleted:
			return TGStr_ChatEvents_DeletedTheTopic(who,
				((TDChatEventForumTopicDeleted *)action).topicInfo.name ?: @"");
		case TDChatEventActionKindChatEventForumTopicPinned: {
			TDChatEventForumTopicPinned *event = (TDChatEventForumTopicPinned *)action;
			if (event.tdNewTopicInfo)
				return TGStr_ChatEvents_PinnedTheTopic(who, event.tdNewTopicInfo.name ?: @"");
			return TGStr_ChatEvents_UnpinnedTheTopic(who, event.oldTopicInfo.name ?: @"");
		}
		default: {
			NSMutableString *words = [NSMutableString string];
			NSString *name = TGCMEventActionName(action);
			for (NSInteger i = 0; i < name.length; i++) {
				unichar c = [name characterAtIndex:i];
				if (i && c >= 'A' && c <= 'Z')
					[words appendString:@" "];
				[words appendFormat:@"%C", c];
			}
			return TGStr_ChatEvents_Text(who, [words lowercaseString]);
		}
	}
}
