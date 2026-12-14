#import "TDError.h"
#import "TDLib.h"
#import "TGProfileViewController.h"
#import "TGFriendlyError.h"
#import "TGProfileViewControllerInternal.h"
#import "TGProfileButtonsCell.h"
#import "TGProfilePermissionsController.h"
#import "TGProfileStatisticsController.h"
#import "TGProfileBoostsViewController.h"
#import "TGProfileCommonGroupsController.h"
#import "TGProfileLinkJoinsController.h"
#import "TGSimilarChannelsController.h"
#import "TGSimilarChannelsScreenBridge.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGProfileService.h"
#import "TGGroupService.h"
#import "TGGroupsDerivation.h"
#import "TGSettingsService.h"
#import "TGChatService.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGPopupMenu.h"
#import "TGActionSheet.h"
#import "TGForwardPicker.h"
#import "UIView+SafeTint.h"
#import "TGImageDecode.h"
#import "TGColourViewController.h"
#import "TGEmojiStatusPickerViewController.h"
#import "TGChatViewController.h"
#import "TGLazyFramework.h"
#import <AVFoundation/AVFoundation.h>
#import <AddressBook/AddressBook.h>
#import <ImageIO/ImageIO.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreText/CoreText.h>
#import "TGEmoji.h"
#import "TGDateLabel.h"
#import "TGDateUtils.h"
#import "TGAlertView.h"
#import "TGActionSheetIndexBuilder.h"
#import "TDLib.h"
#import "TGChatManagementDerivation.h"
#import "TGGroupInfo.h"
#import "TGPremiumService.h"
#import "TGProfileViewControllerManagementCategories.h"

@implementation TGProfileViewController (ManagementLoading)

- (void)refreshDerivedManagementRights {
	self.canEditChat = TGChatMemberIsOwner(self.myStatus) || TGChatMemberRights(self.myStatus).canChangeInfo;
}

- (void)loadManagement {
	if (self.userId || !self.chatId)
		return;
	__weak typeof(self) weakSelf = self;
	[TGProfileService myAdministratorRightsForChat:self.chatId
										completion:^(TDChatMemberStatus *status, TDError *error) {
											TGProfileViewController *strongSelf = weakSelf;
											if (!strongSelf)
												return;
											if (!error)
												strongSelf.myStatus = status;
											[strongSelf refreshDerivedManagementRights];
											[strongSelf rebuildManageRows];
										}];
	[TGGroupService groupInfoForChatId:self.chatId completion:^(TDChat *chat, TDBasicGroup *basicGroup, TDBasicGroupFullInfo *basicGroupFullInfo, TDSupergroup *supergroup, TDSupergroupFullInfo *supergroupFullInfo, TDError *error) {
		if (error) {
			if (!weakSelf.managementLoaded) {
				weakSelf.managementLoaded = YES;
				weakSelf.canListMembers = !weakSelf.channelChat;
			}
			[weakSelf rebuildManageRows];
			return;
		}
		TDChatMemberStatus *myStatus = supergroup ? supergroup.status : basicGroup.status;
		BOOL owner = myStatus.kind == TDChatMemberStatusKindChatMemberStatusCreator;
		BOOL admin = owner || myStatus.kind == TDChatMemberStatusKindChatMemberStatusAdministrator;
		weakSelf.chatAdmin = admin;
		weakSelf.chatOwner = owner;
		if (!admin) {
			weakSelf.adminCount = 0;
			weakSelf.inviteLinkCount = 0;
			weakSelf.pendingJoinRequestsKnown = NO;
			weakSelf.manageFlagsKnown = NO;
			weakSelf.signaturesKnown = NO;
			weakSelf.discussionKnown = NO;
			weakSelf.canGetStatistics = NO;
			weakSelf.canHideMembers = NO;
			weakSelf.canToggleAntiSpam = NO;
		}
		weakSelf.unrestrictBoostCount = supergroupFullInfo.unrestrictBoostCount;
		weakSelf.automaticTranslation = supergroup.hasAutomaticTranslation;
		weakSelf.channelMainProfileTab = TGGroupsProfileTabName(supergroupFullInfo.mainProfileTab);
		weakSelf.videoChatGroupCallId = chat.videoChat.groupCallId;
		weakSelf.videoChatHasParticipants = chat.videoChat.hasParticipants;
		weakSelf.activeUsernames = supergroup ? supergroup.usernames.activeUsernames : @[];
		weakSelf.disabledUsernames = supergroup ? supergroup.usernames.disabledUsernames : @[];
		weakSelf.editableUsername = supergroup.usernames.editableUsername;
		[weakSelf refreshDerivedManagementRights];
		weakSelf.channelChat = supergroup.isChannel;
		weakSelf.supergroupChat = supergroup != nil;
		weakSelf.forumChat = supergroup.isForum;
		weakSelf.slowModeDelayKnown = YES;
		weakSelf.slowModeDelay = supergroupFullInfo.slowModeDelay;
		weakSelf.hasRestrictedSendPermissions = TGGroupsChatPermissionsRestricted(chat.permissions);

		weakSelf.historyAvailable = supergroup ? supergroupFullInfo.isAllHistoryAvailable : YES;
		weakSelf.hiddenMembers = supergroupFullInfo.hasHiddenMembers;
		weakSelf.canHideMembers = supergroup ? supergroupFullInfo.canHideMembers : basicGroupFullInfo.canHideMembers;
		weakSelf.canSetStickerSet = supergroupFullInfo.canSetStickerSet;
		weakSelf.antiSpam = supergroupFullInfo.hasAggressiveAntiSpamEnabled;
		weakSelf.canToggleAntiSpam = supergroup ? supergroupFullInfo.canToggleAggressiveAntiSpam : basicGroupFullInfo.canToggleAggressiveAntiSpam;
		weakSelf.directMessagesGroup = supergroup.hasDirectMessagesGroup;
		weakSelf.directMessagesStarCountKnown = YES;
		weakSelf.directMessagesStarCount = supergroup.paidMessageStarCount;
		weakSelf.directMessagesChatId = supergroupFullInfo.directMessagesChatId;
		weakSelf.pendingJoinRequestsKnown = YES;
		weakSelf.pendingJoinRequests = supergroupFullInfo.inviteLink.pendingJoinRequestCount;

		weakSelf.groupTitle = chat.title;
		weakSelf.canListMembers = (supergroup ? supergroupFullInfo.canGetMembers : YES) || admin || !weakSelf.channelChat;
		weakSelf.managementLoaded = YES;
		weakSelf.restrictionReason = supergroup.restrictionInfo.restrictionReason;
		[weakSelf rebuildManageRows];
		[weakSelf rebuildDetailRows];
		[weakSelf loadChannelExtras];
		[weakSelf loadForumTopicCount];
	}];
}

- (void)loadChannelExtras {
	if (self.userId || !self.chatId)
		return;
	__weak typeof(self) weakSelf = self;

	[TGProfileService groupMemberCount:self.chatId completion:^(NSInteger count, TDError *error) {
		if (error || count <= 0 || count == weakSelf.memberCount)
			return;
		weakSelf.memberCount = count;
		[weakSelf rebuildManageRows];
	}];
	if (self.channelChat)
		[TGProfileService similarChatCountForChat:self.chatId completion:^(NSInteger count, TDError *error) {
			if (error || count == weakSelf.similarChannelsCount)
				return;
			weakSelf.similarChannelsCount = count;
			[weakSelf rebuildManageRows];
		}];
	[self loadViewAsTopics];
	[self loadAdministrationSummary];

	[TGProfileService canGetStatisticsForChat:self.chatId completion:^(BOOL canGet, TDError *error) {
		if (error || !canGet)
			return;
		weakSelf.canGetStatistics = YES;
		[weakSelf rebuildManageRows];
	}];

	if (self.chatAdmin)
		[self loadManagementFlags];

	if (!self.channelChat && !self.supergroupChat)
		return;

	[self loadBoostSummary];

	if (!self.channelChat)
		return;

	[self loadChannelSignatures];
	[self loadDiscussionGroupLink];
}

- (void)loadManagementFlags {
	__weak typeof(self) weakSelf = self;
	[TGProfileService managementInfoForChat:self.chatId
								 completion:^(TGGroupInfo *info, TDError *error) {
									 if (error || !info)
										 return;
									 TDChat *chat = info.chat;
									 weakSelf.protectedContent = chat.hasProtectedContent;
									 weakSelf.pendingJoinRequestsKnown = chat.pendingJoinRequests != nil;
									 if (weakSelf.pendingJoinRequestsKnown)
										 weakSelf.pendingJoinRequests = chat.pendingJoinRequests.totalCount;
									 if (info.supergroupFullInfo) {
										 TDSupergroupFullInfo *full = info.supergroupFullInfo;
										 weakSelf.historyAvailable = full.isAllHistoryAvailable;
										 weakSelf.hiddenMembers = full.hasHiddenMembers;
										 weakSelf.canHideMembers = full.canHideMembers;
										 weakSelf.antiSpam = full.hasAggressiveAntiSpamEnabled;
										 weakSelf.canToggleAntiSpam = full.canToggleAggressiveAntiSpam;
									 } else if (info.basicGroupFullInfo) {
										 TDBasicGroupFullInfo *full = info.basicGroupFullInfo;
										 weakSelf.historyAvailable = YES;
										 weakSelf.hiddenMembers = NO;
										 weakSelf.canHideMembers = full.canHideMembers;
										 weakSelf.antiSpam = NO;
										 weakSelf.canToggleAntiSpam = full.canToggleAggressiveAntiSpam;
									 }
									 weakSelf.manageFlagsKnown = YES;
									 [weakSelf rebuildManageRows];
								 }];
}

- (void)loadBoostSummary {
	__weak typeof(self) weakSelf = self;
	[TGPremiumService chatBoostStatusWithChatId:self.chatId completion:^(TDChatBoostStatus *status, TDError *error) {
		if (error || !status)
			return;
		weakSelf.boostsKnown = YES;
		weakSelf.boostLevel = status.level;
		[weakSelf rebuildManageRows];
	}];
}

- (void)loadChannelSignatures {
	__weak typeof(self) weakSelf = self;
	[TGProfileService channelSignaturesForChat:self.chatId
									completion:^(TDSupergroup *group, TDError *error) {
										if (error || !group)
											return;
										weakSelf.signaturesKnown = YES;
										weakSelf.signMessages = group.signMessages;
										weakSelf.showAuthorProfiles = group.showMessageSender;
										[weakSelf rebuildManageRows];
									}];
}

- (void)loadDiscussionGroupLink {
	__weak typeof(self) weakSelf = self;
	[TGProfileService discussionGroupForChannel:self.chatId linked:^int64_t(NSNumber *linkedChatId, TDError *error) {
		if (error)
			return 0;
		TGProfileViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return 0;
		int64_t newChatId = [linkedChatId isKindOfClass:[NSNumber class]]
			? [linkedChatId longLongValue]
			: 0;
		BOOL changed = !strongSelf.discussionKnown || newChatId != strongSelf.discussionChatId;
		strongSelf.discussionKnown = YES;
		strongSelf.discussionChatId = newChatId;
		if (changed) {
			if (!newChatId)
				strongSelf.discussionTitle = nil;
			[strongSelf rebuildManageRows];
		}
		return newChatId;
	} title:^(int64_t chatId, NSString *title, TDError *error) {
		TGProfileViewController *strongSelf2 = weakSelf;
		if (!strongSelf2 || strongSelf2.discussionChatId != chatId)
			return;
		NSString *resolvedTitle = TGProfileText(title);
		if ([(strongSelf2.discussionTitle) isEqualToString:resolvedTitle])
			return;
		strongSelf2.discussionTitle = resolvedTitle;
		[strongSelf2 rebuildManageRows];
	}];
}

- (void)loadAdministrationSummary {
	if (!self.chatAdmin || !self.chatId)
		return;
	__weak typeof(self) weakSelf = self;

	[TGProfileService administratorsInGroup:self.chatId completion:^(NSArray *admins, TDError *error) {
		if (error || ![admins isKindOfClass:[NSArray class]])
			return;
		weakSelf.adminCount = (NSInteger)admins.count;
		[weakSelf rebuildManageRows];
	}];

	[TGProfileService inviteLinkCountsInGroup:self.chatId completion:^(NSArray *counts, TDError *error) {
		if (error || ![counts isKindOfClass:[NSArray class]])
			return;
		NSInteger total = 0;
		for (id entry in counts) {
			if (![entry isKindOfClass:[NSDictionary class]])
				continue;
			if (![[entry objectForKey:@"isMe"] boolValue])
				continue;
			id count = [entry objectForKey:@"linkCount"];
			if ([count isKindOfClass:[NSNumber class]])
				total += [count integerValue];
		}
		weakSelf.inviteLinkCount = total;
		[weakSelf rebuildManageRows];
	}];

	[TGProfileService pendingJoinRequestCountForChat:self.chatId completion:^(NSInteger count, TDError *error) {
		if (error)
			return;
		NSInteger kept = count < 0 ? 0 : count;
		if (weakSelf.pendingJoinRequestsKnown && kept == weakSelf.pendingJoinRequests)
			return;
		weakSelf.pendingJoinRequestsKnown = YES;
		weakSelf.pendingJoinRequests = kept;
		[weakSelf rebuildManageRows];
	}];

	[TGProfileService membersJoinedViaPrimaryInviteLinkInChat:self.chatId limit:1 completion:^(NSArray *members, NSInteger total, TDError *error) {
		if (!error)
			weakSelf.primaryLinkJoinCount = total;
	}];

	if (self.primaryInviteLink.length)
		return;
	[TGGroupService primaryInviteLinkForGroup:self.chatId
									 completion:^(TDChatInviteLink *link, TDError *error) {
										 NSString *text = !error && link
											 ? TGProfileText(link.inviteLink)
											 : nil;
										 if (!text)
											 return;
										 weakSelf.primaryInviteLink = text;
										 [weakSelf setDetail:text forLabel:@"invite link"];
									 }];
}

@end
