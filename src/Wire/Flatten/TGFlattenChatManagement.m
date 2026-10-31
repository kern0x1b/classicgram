#import "TGFlattenChatManagement.h"
#import "TDLib.h"
#import "TGDateUtils.h"
#import "TGForumsDerivation.h"
#import "TGStrings.h"
#import "TGLocalization.h"

NSString *TGCMStatusName(TDChatMemberStatus *status) {
	if (status.kind == TDChatMemberStatusKindChatMemberStatusCreator)
		return @"creator";
	if (status.kind == TDChatMemberStatusKindChatMemberStatusAdministrator)
		return @"administrator";
	return @"member";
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
		case TDChatEventActionKindChatEventMessageDeleted: return ((TDChatEventMessageDeleted *)action).message;
		case TDChatEventActionKindChatEventMessagePinned: return ((TDChatEventMessagePinned *)action).message;
		case TDChatEventActionKindChatEventMessageUnpinned: return ((TDChatEventMessageUnpinned *)action).message;
		case TDChatEventActionKindChatEventPollStopped: return ((TDChatEventPollStopped *)action).message;
		case TDChatEventActionKindChatEventMessageEdited: return ((TDChatEventMessageEdited *)action).tdNewMessage;
		case TDChatEventActionKindUnknown:
		case TDChatEventActionKindChatEventAccentColorChanged:
		case TDChatEventActionKindChatEventActiveUsernamesChanged:
		case TDChatEventActionKindChatEventAutomaticTranslationToggled:
		case TDChatEventActionKindChatEventAvailableReactionsChanged:
		case TDChatEventActionKindChatEventBackgroundChanged:
		case TDChatEventActionKindChatEventCustomEmojiStickerSetChanged:
		case TDChatEventActionKindChatEventDescriptionChanged:
		case TDChatEventActionKindChatEventEmojiStatusChanged:
		case TDChatEventActionKindChatEventForumTopicCreated:
		case TDChatEventActionKindChatEventForumTopicDeleted:
		case TDChatEventActionKindChatEventForumTopicEdited:
		case TDChatEventActionKindChatEventForumTopicPinned:
		case TDChatEventActionKindChatEventForumTopicToggleIsClosed:
		case TDChatEventActionKindChatEventForumTopicToggleIsHidden:
		case TDChatEventActionKindChatEventHasAggressiveAntiSpamEnabledToggled:
		case TDChatEventActionKindChatEventHasProtectedContentToggled:
		case TDChatEventActionKindChatEventInviteLinkDeleted:
		case TDChatEventActionKindChatEventInviteLinkEdited:
		case TDChatEventActionKindChatEventInviteLinkRevoked:
		case TDChatEventActionKindChatEventInvitesToggled:
		case TDChatEventActionKindChatEventIsAllHistoryAvailableToggled:
		case TDChatEventActionKindChatEventIsForumToggled:
		case TDChatEventActionKindChatEventLinkedChatChanged:
		case TDChatEventActionKindChatEventLocationChanged:
		case TDChatEventActionKindChatEventMemberInvited:
		case TDChatEventActionKindChatEventMemberJoined:
		case TDChatEventActionKindChatEventMemberJoinedByInviteLink:
		case TDChatEventActionKindChatEventMemberJoinedByRequest:
		case TDChatEventActionKindChatEventMemberLeft:
		case TDChatEventActionKindChatEventMemberPromoted:
		case TDChatEventActionKindChatEventMemberRestricted:
		case TDChatEventActionKindChatEventMemberSubscriptionExtended:
		case TDChatEventActionKindChatEventMemberTagChanged:
		case TDChatEventActionKindChatEventMessageAutoDeleteTimeChanged:
		case TDChatEventActionKindChatEventPermissionsChanged:
		case TDChatEventActionKindChatEventPhotoChanged:
		case TDChatEventActionKindChatEventProfileAccentColorChanged:
		case TDChatEventActionKindChatEventShowMessageSenderToggled:
		case TDChatEventActionKindChatEventSignMessagesToggled:
		case TDChatEventActionKindChatEventSlowModeDelayChanged:
		case TDChatEventActionKindChatEventStickerSetChanged:
		case TDChatEventActionKindChatEventTitleChanged:
		case TDChatEventActionKindChatEventUsernameChanged:
		case TDChatEventActionKindChatEventVideoChatCreated:
		case TDChatEventActionKindChatEventVideoChatEnded:
		case TDChatEventActionKindChatEventVideoChatMuteNewParticipantsToggled:
		case TDChatEventActionKindChatEventVideoChatParticipantIsMutedToggled:
		case TDChatEventActionKindChatEventVideoChatParticipantVolumeLevelChanged:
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
		case TDChatEventActionKindChatEventMemberInvited: return ((TDChatEventMemberInvited *)action).userId;
		case TDChatEventActionKindChatEventMemberPromoted: return ((TDChatEventMemberPromoted *)action).userId;
		case TDChatEventActionKindChatEventMemberTagChanged: return ((TDChatEventMemberTagChanged *)action).userId;
		case TDChatEventActionKindChatEventMemberRestricted: return TGCMSenderUserId(((TDChatEventMemberRestricted *)action).memberId);
		case TDChatEventActionKindChatEventVideoChatParticipantIsMutedToggled:
			return TGCMSenderUserId(((TDChatEventVideoChatParticipantIsMutedToggled *)action).participantId);
		case TDChatEventActionKindChatEventVideoChatParticipantVolumeLevelChanged:
			return TGCMSenderUserId(((TDChatEventVideoChatParticipantVolumeLevelChanged *)action).participantId);
		case TDChatEventActionKindUnknown:
		case TDChatEventActionKindChatEventAccentColorChanged:
		case TDChatEventActionKindChatEventActiveUsernamesChanged:
		case TDChatEventActionKindChatEventAutomaticTranslationToggled:
		case TDChatEventActionKindChatEventAvailableReactionsChanged:
		case TDChatEventActionKindChatEventBackgroundChanged:
		case TDChatEventActionKindChatEventCustomEmojiStickerSetChanged:
		case TDChatEventActionKindChatEventDescriptionChanged:
		case TDChatEventActionKindChatEventEmojiStatusChanged:
		case TDChatEventActionKindChatEventForumTopicCreated:
		case TDChatEventActionKindChatEventForumTopicDeleted:
		case TDChatEventActionKindChatEventForumTopicEdited:
		case TDChatEventActionKindChatEventForumTopicPinned:
		case TDChatEventActionKindChatEventForumTopicToggleIsClosed:
		case TDChatEventActionKindChatEventForumTopicToggleIsHidden:
		case TDChatEventActionKindChatEventHasAggressiveAntiSpamEnabledToggled:
		case TDChatEventActionKindChatEventHasProtectedContentToggled:
		case TDChatEventActionKindChatEventInviteLinkDeleted:
		case TDChatEventActionKindChatEventInviteLinkEdited:
		case TDChatEventActionKindChatEventInviteLinkRevoked:
		case TDChatEventActionKindChatEventInvitesToggled:
		case TDChatEventActionKindChatEventIsAllHistoryAvailableToggled:
		case TDChatEventActionKindChatEventIsForumToggled:
		case TDChatEventActionKindChatEventLinkedChatChanged:
		case TDChatEventActionKindChatEventLocationChanged:
		case TDChatEventActionKindChatEventMemberJoined:
		case TDChatEventActionKindChatEventMemberJoinedByInviteLink:
		case TDChatEventActionKindChatEventMemberJoinedByRequest:
		case TDChatEventActionKindChatEventMemberLeft:
		case TDChatEventActionKindChatEventMemberSubscriptionExtended:
		case TDChatEventActionKindChatEventMessageAutoDeleteTimeChanged:
		case TDChatEventActionKindChatEventMessageDeleted:
		case TDChatEventActionKindChatEventMessageEdited:
		case TDChatEventActionKindChatEventMessagePinned:
		case TDChatEventActionKindChatEventMessageUnpinned:
		case TDChatEventActionKindChatEventPermissionsChanged:
		case TDChatEventActionKindChatEventPhotoChanged:
		case TDChatEventActionKindChatEventPollStopped:
		case TDChatEventActionKindChatEventProfileAccentColorChanged:
		case TDChatEventActionKindChatEventShowMessageSenderToggled:
		case TDChatEventActionKindChatEventSignMessagesToggled:
		case TDChatEventActionKindChatEventSlowModeDelayChanged:
		case TDChatEventActionKindChatEventStickerSetChanged:
		case TDChatEventActionKindChatEventTitleChanged:
		case TDChatEventActionKindChatEventUsernameChanged:
		case TDChatEventActionKindChatEventVideoChatCreated:
		case TDChatEventActionKindChatEventVideoChatEnded:
		case TDChatEventActionKindChatEventVideoChatMuteNewParticipantsToggled:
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
	return (oldRights.canManageChat != newRights.canManageChat) + (oldRights.canChangeInfo != newRights.canChangeInfo) +
		(oldRights.canPostMessages != newRights.canPostMessages) + (oldRights.canEditMessages != newRights.canEditMessages) +
		(oldRights.canDeleteMessages != newRights.canDeleteMessages) + (oldRights.canInviteUsers != newRights.canInviteUsers) +
		(oldRights.canRestrictMembers != newRights.canRestrictMembers) + (oldRights.canPinMessages != newRights.canPinMessages) +
		(oldRights.canManageTopics != newRights.canManageTopics) + (oldRights.canPromoteMembers != newRights.canPromoteMembers) +
		(oldRights.canManageVideoChats != newRights.canManageVideoChats) + (oldRights.canPostStories != newRights.canPostStories) +
		(oldRights.canEditStories != newRights.canEditStories) + (oldRights.canDeleteStories != newRights.canDeleteStories) +
		(oldRights.canManageDirectMessages != newRights.canManageDirectMessages) + (oldRights.canManageTags != newRights.canManageTags) +
		(oldRights.isAnonymous != newRights.isAnonymous);
}

static NSInteger TGCMPermissionsDiffCount(TDChatPermissions *oldPermissions, TDChatPermissions *newPermissions) {
	return TGCMRightsDiffCount(oldPermissions.flagDictionary, newPermissions.flagDictionary);
}

static NSString *TGCMFillActorAndTarget(NSString *pattern, NSString *actor, NSString *target) {
	NSString *filled = [pattern stringByReplacingOccurrencesOfString:@"{actor}" withString:actor ?: @""];
	return [filled stringByReplacingOccurrencesOfString:@"{target}" withString:target ?: @""];
}

NSString *TGCMMemberPromotedText(TDChatEventAction *action, NSString *who, NSString *targetName) {
	TDChatEventMemberPromoted *event = (TDChatEventMemberPromoted *)action;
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

NSString *TGCMMemberRestrictedText(TDChatEventAction *action, NSString *who, NSString *targetName) {
	TDChatEventMemberRestricted *event = (TDChatEventMemberRestricted *)action;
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

NSString *TGCMMessageEditedText(TDChatEventAction *action, NSString *who) {
	TDChatEventMessageEdited *event = (TDChatEventMessageEdited *)action;
	NSString *oldText = TGForumsMessagePreview(event.oldMessage);
	NSString *newText = TGForumsMessagePreview(event.tdNewMessage);
	if (oldText.length && newText.length && ![oldText isEqualToString:newText])
		return TGStr_ChatEvents_EditedAMessageFromTo(who, oldText, newText);
	return TGStr_ChatEvents_EditedAMessage(who);
}

NSString *TGCMMessageDeletedText(TDChatEventAction *action, NSString *who) {
	NSString *text = TGForumsMessagePreview(((TDChatEventMessageDeleted *)action).message);
	if (text.length)
		return TGStr_ChatEvents_DeletedAMessageWithText(who, text);
	return TGStr_ChatEvents_DeletedAMessage(who);
}

NSString *TGCMMemberTagChangedText(TDChatEventAction *action, NSString *who, NSString *targetName) {
	NSString *newTag = ((TDChatEventMemberTagChanged *)action).tdNewTag;
	if (newTag.length)
		return TGStr_ChatEvents_ChangedTagTo(who, targetName, newTag);
	return TGStr_ChatEvents_RemovedTag(who, targetName);
}

NSString *TGCMMemberSubscriptionExtendedText(TDChatEventAction *action, NSString *who) {
	TDChatMemberStatus *newStatus = ((TDChatEventMemberSubscriptionExtended *)action).tdNewStatus;
	int32_t untilDate = newStatus.kind == TDChatMemberStatusKindChatMemberStatusMember
		? ((TDChatMemberStatusMember *)newStatus).memberUntilDate : 0;
	if (untilDate)
		return TGStr_ChatEvents_ExtendedTheirSubscriptionUntil(who, [TGDateUtils stringForUntil:untilDate]);
	return TGStr_ChatEvents_ExtendedTheirSubscription(who);
}

NSString *TGCMPermissionsChangedText(TDChatEventAction *action, NSString *who) {
	TDChatEventPermissionsChanged *event = (TDChatEventPermissionsChanged *)action;
	NSInteger changed = TGCMPermissionsDiffCount(event.oldPermissions, event.tdNewPermissions);
	if (changed > 0)
		return TGStr_ChatEvents_ChangedThePermissionsCount(who, (long)changed);
	return TGStr_ChatEvents_ChangedThePermissions(who);
}

NSString *TGCMVolumeLevelChangedText(TDChatEventAction *action, NSString *who, NSString *targetName) {
	return TGStr_ChatEvents_ChangedVolumeTo(who, targetName,
		(long)(((TDChatEventVideoChatParticipantVolumeLevelChanged *)action).volumeLevel / 100));
}

NSString *TGCMForumTopicCreatedText(TDChatEventAction *action, NSString *who) {
	return TGStr_ChatEvents_CreatedTheTopic(who, ((TDChatEventForumTopicCreated *)action).topicInfo.name ?: @"");
}

NSString *TGCMForumTopicEditedText(TDChatEventAction *action, NSString *who) {
	TDChatEventForumTopicEdited *event = (TDChatEventForumTopicEdited *)action;
	NSString *oldName = event.oldTopicInfo.name ?: @"";
	NSString *newName = event.tdNewTopicInfo.name ?: @"";
	if (newName.length && ![newName isEqualToString:oldName])
		return TGStr_ChatEvents_RenamedTheTopicTo(who, oldName, newName);
	return TGStr_ChatEvents_EditedTheTopic(who, newName.length ? newName : oldName);
}

NSString *TGCMForumTopicToggleIsClosedText(TDChatEventAction *action, NSString *who) {
	TDForumTopicInfo *topic = ((TDChatEventForumTopicToggleIsClosed *)action).topicInfo;
	return topic.isClosed ? TGStr_ChatEvents_ClosedTheTopic(who, topic.name ?: @"")
		: TGStr_ChatEvents_ReopenedTheTopic(who, topic.name ?: @"");
}

NSString *TGCMForumTopicToggleIsHiddenText(TDChatEventAction *action, NSString *who) {
	TDForumTopicInfo *topic = ((TDChatEventForumTopicToggleIsHidden *)action).topicInfo;
	return topic.isHidden ? TGStr_ChatEvents_HidTheTopic(who, topic.name ?: @"")
		: TGStr_ChatEvents_UnhidTheTopic(who, topic.name ?: @"");
}

NSString *TGCMForumTopicDeletedText(TDChatEventAction *action, NSString *who) {
	return TGStr_ChatEvents_DeletedTheTopic(who, ((TDChatEventForumTopicDeleted *)action).topicInfo.name ?: @"");
}

NSString *TGCMForumTopicPinnedText(TDChatEventAction *action, NSString *who) {
	TDChatEventForumTopicPinned *event = (TDChatEventForumTopicPinned *)action;
	if (event.tdNewTopicInfo)
		return TGStr_ChatEvents_PinnedTheTopic(who, event.tdNewTopicInfo.name ?: @"");
	return TGStr_ChatEvents_UnpinnedTheTopic(who, event.oldTopicInfo.name ?: @"");
}
