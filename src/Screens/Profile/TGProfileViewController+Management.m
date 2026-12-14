#import "TDError.h"
#import "TGAccountInfoService.h"
#import "TGChatManagementService.h"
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

@implementation TGProfileViewController (Management)

- (void)refreshDerivedManagementRights {
	self.canEditChat = TGChatMemberIsOwner(self.myStatus) || TGChatMemberRights(self.myStatus).canChangeInfo;
}

- (void)loadManagement {
	if (self.userId || !self.chatId)
		return;
	__weak typeof(self) weakSelf = self;
	[TGChatManagementService myRightsInChat:self.chatId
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
		weakSelf.channelMainProfileTab = supergroupFullInfo.mainProfileTab;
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

- (void)rebuildManageRows {
	if (!self.managementLoaded)
		return;
	BOOL admin = self.chatAdmin;
	NSMutableArray *rows = [NSMutableArray array];
	[self appendVideoChatManageRowsTo:rows];
	[self appendMembershipManageRowsTo:rows admin:admin];
	[self appendChatEditingManageRowsTo:rows];
	[self appendChannelManageRowsTo:rows admin:admin];
	[self appendGroupManageRowsTo:rows admin:admin];
	[self appendFlagManageRowsTo:rows admin:admin];
	if (self.canGetStatistics)
		[rows addObject:@[ TGStr_Stats_Statistics(), @"stats", @"" ]];
	if (self.boostsKnown)
		[rows addObject:@[ TGStr_Stats_Boosts(), @"boosts",
			TGStr_ChannelBoost_Level([@(self.boostLevel) stringValue]) ]];
	self.manageRows = rows;
	[self refreshScreen];
}

- (void)appendVideoChatManageRowsTo:(NSMutableArray *)rows {
	if (self.videoChatGroupCallId <= 0 || !self.videoChatHasParticipants)
		return;
	[rows addObject:@[ TGStr_VoiceChat_Title(), @"videochat",
		self.videoChatHasParticipants ? TGStr_GroupInfo_VideoChatActive() : TGStr_GroupInfo_VideoChatLive() ]];
}

- (void)appendMembershipManageRowsTo:(NSMutableArray *)rows admin:(BOOL)admin {
	if (self.canListMembers)
		[rows addObject:@[ TGStr_Compose_ChannelMembers(), @"members",
			(self.memberCount > 0
					? [NSString stringWithFormat:@"%ld",
						  (long)self.memberCount]
					: @"") ]];
	if (admin) {
		[rows addObject:@[ TGStr_GroupInfo_Administrators(), @"admins",
			(self.adminCount > 0
					? [NSString stringWithFormat:@"%ld",
						  (long)self.adminCount]
					: @"") ]];
		if ((TGChatMemberIsOwner(self.myStatus) || TGChatMemberRights(self.myStatus).canInviteUsers))
			[rows addObject:@[ TGStr_GroupInfo_InviteLinks(), @"links",
				(self.inviteLinkCount > 0
						? [NSString stringWithFormat:@"%ld",
							  (long)self.inviteLinkCount]
						: @"") ]];
		[rows addObject:@[ TGStr_Group_Info_AdminLog(), @"events", @"" ]];
	}
}

- (void)appendChatEditingManageRowsTo:(NSMutableArray *)rows {
	if (!self.canEditChat)
		return;
	[rows addObject:@[ (self.channelChat ? TGStr_GroupInfo_ChannelListNamePlaceholder() : TGStr_GroupInfo_GroupNamePlaceholder()),
		@"title", self.groupTitle ]];
	[rows addObject:@[ TGStr_Channel_Edit_AboutItem(), @"description",
		(self.chatDescription.length ? self.chatDescription : nil) ]];
	[rows addObject:@[ TGStr_Settings_SetPhoto(), @"photo", @"" ]];
}

- (void)appendChannelManageRowsTo:(NSMutableArray *)rows admin:(BOOL)admin {
	if (self.channelChat && self.similarChannelsCount > 0)
		[rows addObject:@[ TGStr_PeerInfo_PaneRecommended(self.similarChannelsCount), @"similar", @"" ]];
	if (self.channelChat && self.signaturesKnown && (TGChatMemberIsOwner(self.myStatus) || TGChatMemberRights(self.myStatus).canChangeInfo)) {
		[rows addObject:@[ TGStr_Channel_SignMessages(), @"signatures",
			(self.signMessages ? TGStr_PrivacySettings_PasscodeOn() : TGStr_PrivacySettings_PasscodeOff()) ]];
		if (self.signMessages)
			[rows addObject:@[ TGStr_Channel_ShowAuthors(), @"authors",
				(self.showAuthorProfiles ? TGStr_PrivacySettings_PasscodeOn() : TGStr_PrivacySettings_PasscodeOff()) ]];
	}
	if (admin && self.channelChat && self.discussionKnown)
		[rows addObject:@[ TGStr_VoiceChat_DiscussionGroup(), @"discussion",
			(self.discussionChatId ? (self.discussionTitle ?: TGStr_Conversation_InfoGroup())
								   : TGStr_PrivacySettings_PasscodeOff()) ]];
	if (self.chatOwner && self.channelChat && self.managementLoaded && self.directMessagesStarCountKnown)
		[rows addObject:@[ TGStr_Chat_Monoforum_Subtitle(), @"directmessages",
			(self.directMessagesGroup
					? (self.directMessagesStarCount > 0
							  ? TGStr_Privacy_Messages_Stars(self.directMessagesStarCount)
							  : TGStr_Chat_PostSuggestion_PriceFree())
					: TGStr_PeerInfo_AllowChannelMessages_Off()) ]];
	if (admin && self.channelChat && self.managementLoaded)
		[rows addObject:@[ TGStr_Channel_Info_AutoTranslate(), @"autotranslate",
			(self.automaticTranslation ? TGStr_PrivacySettings_PasscodeOn() : TGStr_PrivacySettings_PasscodeOff()) ]];
	if (admin && self.channelChat && self.canEditChat && self.managementLoaded)
		[rows addObject:@[ TGStr_GroupInfo_ProfileOpensOn(), @"channelprofiletab",
			([self.channelMainProfileTab isKindOfClass:TDProfileTabGifts.class]
					? TGStr_PeerInfo_PaneGifts()
					: TGStr_ChatList_Search_FilterGlobalPosts()) ]];
	if (admin && self.channelChat && self.canEditChat) {
		[rows addObject:@[ TGStr_NameColor_Title_Account(), @"chatcolour", @"" ]];
		[rows addObject:@[ TGStr_Premium_EmojiStatus(), @"chatemojistatus", @"" ]];
	}
	[self appendUsernamesManageRowTo:rows];
}

- (void)appendUsernamesManageRowTo:(NSMutableArray *)rows {
	if (!(self.chatOwner && self.supergroupChat))
		return;
	NSInteger count = self.activeUsernames.count + self.disabledUsernames.count;
	[rows addObject:@[ TGStr_Settings_Usernames(), @"usernames",
		(count > 0 ? [NSString stringWithFormat:@"%ld", (long)count] : @"") ]];
}

- (void)appendGroupManageRowsTo:(NSMutableArray *)rows admin:(BOOL)admin {
	if (!(admin && !self.channelChat))
		return;
	if ((TGChatMemberIsOwner(self.myStatus) || TGChatMemberRights(self.myStatus).canRestrictMembers))
		[rows addObject:@[ TGStr_GroupInfo_Permissions(), @"permissions", @"" ]];
	if (self.supergroupChat) {
		if (self.slowModeDelayKnown && (TGChatMemberIsOwner(self.myStatus) || TGChatMemberRights(self.myStatus).canRestrictMembers))
			[rows addObject:@[ TGStr_GroupInfo_Permissions_SlowmodeHeader(), @"slowmode",
				[self slowModeTitle:self.slowModeDelay] ]];
		if ((self.slowModeDelayKnown && self.slowModeDelay > 0) || self.hasRestrictedSendPermissions || self.unrestrictBoostCount > 0)
			[rows addObject:@[ TGStr_GroupInfo_Permissions_DontRestrictBoosters(), @"unrestrictboost",
				(self.unrestrictBoostCount > 0
						? [NSString stringWithFormat:@"%ld",
							  (long)self.unrestrictBoostCount]
						: TGStr_PrivacySettings_PasscodeOff()) ]];
		if (self.canSetStickerSet)
			[rows addObject:@[ TGStr_Stickers_GroupStickers(), @"stickers", @"" ]];
		if (self.chatOwner)
			[rows addObject:@[ TGStr_ChatList_Search_FilterTopics(), @"topics", [self forumRowValue] ]];
			if (self.chatOwner && self.forumChat && self.viewAsTopicsKnown)
				[rows addObject:@[ TGStr_Topics_ViewAsTopics(), @"viewastopics", @"" ]];
		[self appendUsernamesManageRowTo:rows];
		[rows addObject:@[ TGStr_GroupInfo_Permissions_BroadcastConvert(), @"broadcast", @"" ]];
	} else {
		[rows addObject:@[ TGStr_GroupInfo_UpgradeButton(), @"upgrade", @"" ]];
	}
}

- (void)appendFlagManageRowsTo:(NSMutableArray *)rows admin:(BOOL)admin {
	if (!(admin && self.manageFlagsKnown))
		return;
	if (self.supergroupChat && !self.channelChat && (TGChatMemberIsOwner(self.myStatus) || TGChatMemberRights(self.myStatus).canChangeInfo))
		[rows addObject:@[ TGStr_GroupInfo_GroupHistoryShort(), @"history",
			(self.historyAvailable ? TGStr_GroupInfo_GroupHistoryVisible() : TGStr_GroupInfo_GroupHistoryHidden()) ]];
	if (self.canHideMembers && !self.channelChat)
		[rows addObject:@[ TGStr_GroupMembers_HideMembers(), @"hidemembers",
			(self.hiddenMembers ? TGStr_PrivacySettings_PasscodeOn() : TGStr_PrivacySettings_PasscodeOff()) ]];
	if (self.canToggleAntiSpam && self.supergroupChat && !self.channelChat)
		[rows addObject:@[ TGStr_Group_AdminLog_AntiSpamTitle(), @"antispam",
			(self.antiSpam ? TGStr_PrivacySettings_PasscodeOn() : TGStr_PrivacySettings_PasscodeOff()) ]];
	if (self.chatOwner)
		[rows addObject:@[ TGStr_Group_Setup_ForwardingDisabled(), @"protected",
			(self.protectedContent ? TGStr_PrivacySettings_PasscodeOn() : TGStr_PrivacySettings_PasscodeOff()) ]];
	if (self.pendingJoinRequestsKnown && self.pendingJoinRequests > 0 && (self.chatOwner || (TGChatMemberIsOwner(self.myStatus) || TGChatMemberRights(self.myStatus).canInviteUsers)))
		[rows addObject:@[ TGStr_GroupInfo_JoinRequests(), @"requests",
			[NSString stringWithFormat:@"%ld",
				(long)self.pendingJoinRequests] ]];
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
	[TGProfileService discussionGroupForChannel:self.chatId completion:^(NSNumber *linkedChatId, TDError *error) {
		if (error)
			return;
		TGProfileViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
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
		if (!newChatId)
			return;
		[TGChatService titleForChatId:newChatId completion:^(NSString *title, TDError *error) {
			TGProfileViewController *strongSelf2 = weakSelf;
			if (!strongSelf2 || strongSelf2.discussionChatId != newChatId)
				return;
			NSString *resolvedTitle = TGProfileText(title);
			if ([(strongSelf2.discussionTitle) isEqualToString:resolvedTitle])
				return;
			strongSelf2.discussionTitle = resolvedTitle;
			[strongSelf2 rebuildManageRows];
		}];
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

	[TGProfileService inviteLinkCountsInGroup:self.chatId completion:^(NSArray<TDChatInviteLinkCount *> *counts, TDError *error) {
		if (error || !counts)
			return;
		int64_t myId = [TGAccountInfoService me].identifier;
		NSInteger total = 0;
		for (TDChatInviteLinkCount *entry in counts) {
			if (entry.userId == myId)
				total += entry.inviteLinkCount;
		}
		weakSelf.inviteLinkCount = total;
		[weakSelf rebuildManageRows];
	}];

	[TGChatManagementService pendingJoinRequestCountForChat:self.chatId completion:^(NSInteger count, TDError *error) {
		if (error)
			return;
		NSInteger kept = count < 0 ? 0 : count;
		if (weakSelf.pendingJoinRequestsKnown && kept == weakSelf.pendingJoinRequests)
			return;
		weakSelf.pendingJoinRequestsKnown = YES;
		weakSelf.pendingJoinRequests = kept;
		[weakSelf rebuildManageRows];
	}];

	[TGChatManagementService membersJoinedViaPrimaryInviteLinkInChat:self.chatId limit:1 completion:^(NSArray *members, NSInteger total, TDError *error) {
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

- (void)showInviteLinkActions {
	if (!self.primaryInviteLink.length)
		return;
	NSString *title = self.primaryInviteLink;
	if (self.primaryLinkJoinCount > 0)
		title = [NSString stringWithFormat:@"%@\n%@",
			self.primaryInviteLink,
			TGStr_InviteLink_PeopleJoined(self.primaryLinkJoinCount)];
	NSMutableArray *titles = [NSMutableArray arrayWithObject:TGStr_GroupInfo_InviteLink_CopyLink()];
	if (self.chatAdmin && self.primaryLinkJoinCount > 0)
		[titles addObject:TGStr_Profile_WhoJoined()];
	NSInteger revokeIndex = -1;
	if (self.chatAdmin) {
		[titles addObject:TGStr_GroupInfo_InviteLink_RevokeLink()];
		revokeIndex = (NSInteger)titles.count - 1;
	}
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:title
					  delegate:self
				   otherTitles:titles
			  destructiveIndex:revokeIndex
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 92;
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1) inView:self.view];
}

- (void)replacePrimaryInviteLink {
	__weak typeof(self) weakSelf = self;
	[TGGroupService replacePrimaryInviteLinkForGroup:self.chatId completion:^(TDChatInviteLink *link, TDError *error) {
		NSString *text = !error && link
			? TGProfileText(link.inviteLink)
			: nil;
		if (!text) {
			[weakSelf showToast:TGStr_Login_UnknownError()];
			return;
		}
		weakSelf.primaryInviteLink = text;
		weakSelf.primaryLinkJoinCount = 0;
		[weakSelf setDetail:text forLabel:@"invite link"];
		[weakSelf showToast:TGStr_GroupInfo_InviteLink_RevokeAlert_Success()];
	}];
}

- (void)toggleSignatures:(BOOL)authorsRow {
	BOOL sign = self.signMessages;
	BOOL authors = self.showAuthorProfiles;
	if (authorsRow)
		authors = !authors;
	else
		sign = !sign;
	__weak typeof(self) weakSelf = self;
	[TGProfileService setChannelSignaturesForChat:self.chatId signMessages:sign showAuthorProfiles:authors completion:^(TDError *error) {
		if (!error) {
			weakSelf.signMessages = sign;
			weakSelf.showAuthorProfiles = authors;
			[weakSelf rebuildManageRows];
		}
		[weakSelf showToast:(!error ? TGStr_Toast_SignaturesUpdated() : TGStr_Toast_CouldNotChangeSignatures())];
	}];
}

- (void)setHistoryAvailableTo:(BOOL)available {
	if (available == self.historyAvailable)
		return;
	__weak typeof(self) weakSelf = self;
	[TGChatManagementService setChat:self.chatId allHistoryAvailable:available completion:^(TDError *error) {
		if (!error) {
			weakSelf.historyAvailable = available;
			[weakSelf rebuildManageRows];
			[TGProfileService isAllHistoryAvailableForChat:weakSelf.chatId completion:^(BOOL actual, TDError *error) {
				if (error || actual == weakSelf.historyAvailable)
					return;
				weakSelf.historyAvailable = actual;
				[weakSelf rebuildManageRows];
			}];
		}
		NSString *changed = available ? TGStr_Toast_HistoryVisibleToNewMembers() : TGStr_Toast_HistoryHiddenFromNewMembers();
		[weakSelf showToast:(!error ? changed : TGStr_Toast_CouldNotChangeHistorySetting())];
	}];
}

- (void)toggleHiddenMembers {
	BOOL hidden = !self.hiddenMembers;
	__weak typeof(self) weakSelf = self;
	[TGChatManagementService setChat:self.chatId hiddenMembers:hidden
				   completion:^(TDError *error) {
					   if (!error) {
						   weakSelf.hiddenMembers = hidden;
						   [weakSelf rebuildManageRows];
					   }
					   NSString *changed = hidden ? TGStr_Toast_MemberListHidden() : TGStr_Toast_MemberListVisible();
					   [weakSelf showToast:(!error ? changed : TGStr_Toast_CouldNotChangeMemberList())];
				   }];
}

- (void)toggleAntiSpam {
	BOOL enabled = !self.antiSpam;
	__weak typeof(self) weakSelf = self;
	[TGChatManagementService setChat:self.chatId antiSpamEnabled:enabled
				   completion:^(TDError *error) {
					   if (!error) {
						   weakSelf.antiSpam = enabled;
						   [weakSelf rebuildManageRows];
					   }
					   [weakSelf showToast:(!error ? (enabled ? TGStr_Toast_AntiSpamOn() : TGStr_Toast_AntiSpamOff())
											   : TGStr_Toast_CouldNotChangeAntiSpam())];
				   }];
}

- (void)toggleProtectedContent {
	BOOL restricted = !self.protectedContent;
	__weak typeof(self) weakSelf = self;
	[TGChatManagementService setChat:self.chatId protectedContent:restricted
				   completion:^(TDError *error) {
					   if (!error) {
						   weakSelf.protectedContent = restricted;
						   [weakSelf rebuildManageRows];
					   }
					   NSString *changed = restricted ? TGStr_Toast_SavingContentRestricted() : TGStr_Toast_SavingContentAllowed();
					   [weakSelf showToast:(!error ? changed : TGStr_Toast_CouldNotChangeContentProtection())];
				   }];
}

- (NSString *)forumRowValue {
	if (!self.forumChat)
		return TGStr_PrivacySettings_PasscodeOff();
	if (!self.forumTopicsKnown)
		return TGStr_PrivacySettings_PasscodeOn();
	return TGStr_GroupInfo_TopicCount(self.forumTopicCount);
}

- (void)loadViewAsTopics {
	if (!self.chatId || !self.forumChat || !self.chatOwner)
		return;
	__weak typeof(self) weakSelf = self;
	[TGProfileService viewAsTopicsForChat:self.chatId completion:^(BOOL viewAsTopics, TDError *error) {
		if (error)
			return;
		weakSelf.viewAsTopics = viewAsTopics;
		weakSelf.viewAsTopicsKnown = YES;
		[weakSelf rebuildManageRows];
	}];
}

- (void)applyViewAsTopics:(BOOL)viewAsTopics {
	__weak typeof(self) weakSelf = self;
	[TGProfileService setViewAsTopics:viewAsTopics forChat:self.chatId completion:^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error)
			[strongSelf showToast:TGStr_Toast_ViewAsTopicsFailed()];
		else
			strongSelf.viewAsTopics = viewAsTopics;
		[strongSelf rebuildManageRows];
	}];
}

- (void)loadForumTopicCount {
	if (!self.chatId || !self.forumChat)
		return;
	__weak typeof(self) weakSelf = self;
	[TGProfileService forumTopicRowsForChat:self.chatId completion:^(NSArray *topics, TDError *error) {
		if (error)
			return;
		weakSelf.forumTopicsKnown = YES;
		weakSelf.forumTopicCount = (NSInteger)topics.count;
		[weakSelf rebuildManageRows];
	}];
}

- (void)setForumMode:(BOOL)isForum {
	if (!self.chatId)
		return;
	__weak typeof(self) weakSelf = self;
	[TGProfileService managementInfoForChat:self.chatId
								 completion:^(TGGroupInfo *info, TDError *error) {
									 if (error) {
										 [weakSelf showToast:TGStr_Login_UnknownError()];
										 return;
									 }
									 if (!info.supergroup) {
										 [weakSelf showToast:TGStr_Toast_OnlyOwnerCanChangeTopics()];
										 return;
									 }
									 [weakSelf applyForumMode:isForum toSupergroup:info.supergroup.identifier];
								 }];
}

- (void)applyForumMode:(BOOL)isForum toSupergroup:(int64_t)supergroupId {
	__weak typeof(self) weakSelf = self;
	[TGProfileService setSupergroup:supergroupId
							isForum:isForum
							hasTabs:NO
						 completion:^(TDError *error) {
							 if (!error) {
								 weakSelf.forumChat = isForum;
								 weakSelf.forumTopicsKnown = NO;
								 weakSelf.forumTopicCount = 0;
								 [weakSelf rebuildManageRows];
								 [weakSelf loadForumTopicCount];
							 }
							 NSString *changed = isForum ? TGStr_Toast_TopicsTurnedOn() : TGStr_Toast_TopicsTurnedOff();
							 [weakSelf showToast:(error ? TGStr_Toast_OnlyOwnerCanChangeTopics() : changed)];
						 }];
}

- (void)openLinkJoins {
	if (!self.primaryInviteLink.length || !self.navigationController)
		return;
	TGProfileLinkJoinsController *joins =
		[[TGProfileLinkJoinsController alloc] init];
	joins.chatId = self.chatId;
	joins.link = self.primaryInviteLink;
	[self.navigationController pushViewController:joins animated:YES];
}

- (void)openDiscussionGroup {
	if (self.discussionChatId) {
		NSInteger cancelIndex;
		UIActionSheet *sheet = [TGActionSheetIndexBuilder
					sheetWithTitle:TGStr_VoiceChat_DiscussionGroup()
						  delegate:self
					   otherTitles:@[ TGStr_Conversation_LinkDialogOpen(),
						   TGStr_Channel_DiscussionGroup_UnlinkGroup() ]
				  destructiveIndex:-1
					   cancelTitle:TGStr_Common_Cancel()
			destructiveButtonIndex:NULL
				 cancelButtonIndex:&cancelIndex];
		sheet.tag = 76;
		[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1) inView:self.view];
		return;
	}
	__weak typeof(self) weakSelf = self;
	[TGProfileService suitableDiscussionChatsWithCompletion:^(NSArray<TGDiscussionCandidate *> *chats, TDError *error) {
		if (error) {
			[weakSelf showToast:TGStr_Login_UnknownError()];
			return;
		}
		NSMutableArray<TGDiscussionCandidate *> *usable = [NSMutableArray array];
		for (TGDiscussionCandidate *chat in chats)
			if (chat.chatId)
				[usable addObject:chat];
		if (!usable.count) {
			[weakSelf showToast:TGStr_Toast_NoGroupToLink()];
			return;
		}
		weakSelf.discussionCandidates = usable;
		NSMutableArray *titles = [NSMutableArray array];
		for (TGDiscussionCandidate *chat in usable) {
			NSString *title = TGProfileText(chat.title) ?: TGStr_Conversation_InfoGroup();
			NSString *suffix = [weakSelf discussionCandidateIneligibilitySuffix:chat.ineligibility];
			if (suffix.length)
				title = [NSString stringWithFormat:@"%@ (%@)", title, suffix];
			[titles addObject:title];
		}
		NSInteger cancelIndex;
		UIActionSheet *sheet = [TGActionSheetIndexBuilder
					sheetWithTitle:TGStr_Channel_DiscussionGroup_LinkGroup()
						  delegate:weakSelf
					   otherTitles:titles
				  destructiveIndex:-1
					   cancelTitle:TGStr_Common_Cancel()
			destructiveButtonIndex:NULL
				 cancelButtonIndex:&cancelIndex];
		sheet.tag = 75;
		[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(weakSelf.view.bounds), CGRectGetMidY(weakSelf.view.bounds), 1, 1) inView:weakSelf.view];
	}];
}

- (void)linkDiscussionChat:(int64_t)discussionChatId {
	__weak typeof(self) weakSelf = self;
	[TGProfileService setDiscussionGroup:discussionChatId forChannel:self.chatId completion:^(TDError *error) {
		if (!error) {
			weakSelf.discussionChatId = discussionChatId;
			weakSelf.discussionTitle = nil;
			[weakSelf rebuildManageRows];
			if (discussionChatId) {
				[TGChatService titleForChatId:discussionChatId completion:^(NSString *title, TDError *error) {
					weakSelf.discussionTitle = TGProfileText(title);
					[weakSelf rebuildManageRows];
				}];
			}
		}
		NSString *changed = discussionChatId ? TGStr_Toast_DiscussionGroupLinked() : TGStr_Toast_DiscussionGroupRemoved();
		NSString *failure = TGFriendlyErrorText(error.message, TGStr_Toast_CouldNotChangeDiscussionGroup());
		[weakSelf showToast:(!error ? changed : failure)];
	}];
}

- (NSString *)discussionCandidateIneligibilitySuffix:(TGDiscussionIneligibility)ineligibility {
	switch (ineligibility) {
		case TGDiscussionIneligibilityNeedsUpgrade:
			return TGStr_Channel_DiscussionGroup_NeedsUpgradeSuffix();
		case TGDiscussionIneligibilityNeedsHistoryToggle:
			return TGStr_Channel_DiscussionGroup_NeedsHistorySuffix();
		case TGDiscussionIneligibilityNone:
			return nil;
	}
}

- (NSString *)discussionCandidateIneligibilityToast:(TGDiscussionIneligibility)ineligibility {
	switch (ineligibility) {
		case TGDiscussionIneligibilityNeedsUpgrade:
			return TGStr_Toast_DiscussionGroupNeedsUpgrade();
		case TGDiscussionIneligibilityNeedsHistoryToggle:
			return TGStr_Toast_DiscussionGroupNeedsHistoryEnabled();
		case TGDiscussionIneligibilityNone:
			return TGStr_Toast_CouldNotChangeDiscussionGroup();
	}
}

- (void)showSimilarChannels {
	if (!self.chatId)
		return;
	__weak typeof(self) weakSelf = self;
	[TGProfileService similarChatsForChat:self.chatId completion:^(NSArray<TDChat *> *chats, NSInteger total, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[strongSelf showToast:TGStr_Toast_SimilarChannelsLoadFailed()];
			return;
		}
		if (!chats.count) {
			[strongSelf showToast:TGStr_Toast_NoSimilarChannelsFound()];
			return;
		}
		NSInteger shown = MIN((NSUInteger)8, chats.count);
		TGSimilarChannelsController *list = [[TGSimilarChannelsController alloc]
				initWithBridge:[[TGSimilarChannelsScreenBridge alloc] initWithChats:[chats subarrayWithRange:NSMakeRange(0, shown)]
																			   total:MAX(total, (NSInteger)chats.count)]];
		list.onPick = ^(id<TGSimilarChannelsItem> chat) {
			[weakSelf openSimilarChannelId:chat.chatId title:chat.title];
		};
		[strongSelf.navigationController pushViewController:list animated:YES];
	}];
}

- (void)openSimilarChannelId:(int64_t)targetId title:(NSString *)title {
	if (!targetId)
		return;
	[TGProfileService openSimilarChatFromChatId:self.chatId openedChatId:targetId];
	[self openChatId:targetId title:title];
}

- (void)openChatId:(int64_t)chatId title:(NSString *)title {
	if (!chatId)
		return;
	TGChatViewController *chat = [[TGChatViewController alloc] init];
	chat.chatId = chatId;
	chat.chatTitle = title;
	[self.navigationController pushViewController:chat animated:YES];
}

- (NSString *)slowModeTitle:(NSInteger)seconds {
	if (seconds <= 0)
		return TGStr_GroupInfo_Permissions_SlowmodeValue_Off();
	if (seconds < 60)
		return TGStr_GroupInfo_SlowmodeSeconds((long)seconds);
	if (seconds < 3600)
		return TGStr_GroupInfo_SlowmodeMinutes((long)(seconds / 60));
	return TGStr_GroupInfo_SlowmodeHours((long)(seconds / 3600));
}

- (void)openManageAction:(NSString *)action {
	NSUInteger row = [self.manageRows indexOfObjectPassingTest:^BOOL(NSArray *item, NSUInteger index, BOOL *stop) {
		return item.count > 1 && [item[1] isEqualToString:action];
	}];
	if (row != NSNotFound)
		[self openManageRow:(NSInteger)row];
}

- (void)openManageRow:(NSInteger)row {
	if (row < 0 || row >= (NSInteger)self.manageRows.count)
		return;
	NSString *key = self.manageRows[row][1];
	UINavigationController *navigation = self.navigationController;

	if ([key isEqualToString:@"members"] || [key isEqualToString:@"admins"]) {
		[self pushGroupMembersInto:navigation
					   adminsFirst:[key isEqualToString:@"admins"]];
		return;
	}

	if ([key isEqualToString:@"similar"]) {
		[self showSimilarChannels];
		return;
	}

	if ([key isEqualToString:@"links"]) {
		[self pushInviteLinksInto:navigation];
		return;
	}

	if ([key isEqualToString:@"videochat"]) {
		[self pushGroupCallInto:navigation];
		return;
	}

	if ([key isEqualToString:@"events"]) {
		[self pushChatEventsInto:navigation];
		return;
	}

	if ([key isEqualToString:@"title"]) {
		[self promptForChatTitle];
		return;
	}

	if ([key isEqualToString:@"photo"]) {
		[self showChatPhotoActions];
		return;
	}

	if ([key isEqualToString:@"description"]) {
		[self promptForChatDescription];
		return;
	}

	if ([key isEqualToString:@"stickers"]) {
		[self promptForStickerSet];
		return;
	}

	if ([key isEqualToString:@"upgrade"]) {
		[self confirmUpgradeToSupergroup];
		return;
	}

	if ([key isEqualToString:@"broadcast"]) {
		[self confirmConvertToBroadcast];
		return;
	}

	if ([key isEqualToString:@"topics"]) {
		[self confirmForumModeChange];
		return;
	}

	if ([key isEqualToString:@"signatures"] || [key isEqualToString:@"authors"]) {
		[self toggleSignatures:[key isEqualToString:@"authors"]];
		return;
	}

	if ([key isEqualToString:@"history"]) {
		[self showChatHistoryActions];
		return;
	}

	if ([key isEqualToString:@"hidemembers"]) {
		[self toggleHiddenMembers];
		return;
	}

	if ([key isEqualToString:@"antispam"]) {
		[self toggleAntiSpam];
		return;
	}

	if ([key isEqualToString:@"protected"]) {
		[self toggleProtectedContent];
		return;
	}

	if ([key isEqualToString:@"requests"]) {
		[self pushInviteLinksInto:navigation];
		return;
	}

	if ([key isEqualToString:@"discussion"]) {
		[self openDiscussionGroup];
		return;
	}

	if ([key isEqualToString:@"stats"]) {
		[self pushStatisticsInto:navigation];
		return;
	}

	if ([key isEqualToString:@"boosts"]) {
		[self pushBoostsInto:navigation];
		return;
	}

	if ([key isEqualToString:@"permissions"]) {
		[self pushPermissionsInto:navigation];
		return;
	}

	if ([key isEqualToString:@"slowmode"]) {
		[self showSlowModeActions];
		return;
	}

	if ([key isEqualToString:@"directmessages"]) {
		[self openOrToggleDirectMessagesGroup];
		return;
	}

	if ([key isEqualToString:@"autotranslate"]) {
		[self toggleAutomaticTranslation];
		return;
	}

	if ([key isEqualToString:@"unrestrictboost"]) {
		[self showUnrestrictBoostActions];
		return;
	}

	if ([key isEqualToString:@"channelprofiletab"]) {
		[self showChannelMainProfileTabActions];
		return;
	}

	if ([key isEqualToString:@"usernames"]) {
		[self pushUsernamesInto:navigation];
		return;
	}

	if ([key isEqualToString:@"chatcolour"]) {
		[navigation pushViewController:
				[[TGColourViewController alloc] initForChat:self.chatId]
							  animated:YES];
		return;
	}

	if ([key isEqualToString:@"chatemojistatus"]) {
		[navigation pushViewController:
				[[TGEmojiStatusPickerViewController alloc] initForChat:self.chatId]
							  animated:YES];
	}
}

- (void)toggleAutomaticTranslation {
	BOOL enabled = !self.automaticTranslation;
	__weak typeof(self) weakSelf = self;
	[TGProfileService setGroup:self.chatId hasAutomaticTranslation:enabled
					 completion:^(TDError *error) {
						 if (!error) {
							 weakSelf.automaticTranslation = enabled;
							 [weakSelf rebuildManageRows];
						 }
						 NSString *changed = enabled ? TGStr_Toast_AutoTranslationOn() : TGStr_Toast_AutoTranslationOff();
						 [weakSelf showToast:(!error ? changed : TGStr_Toast_CouldNotChangeAutoTranslation())];
					 }];
}

@end
