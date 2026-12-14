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

@implementation TGProfileViewController (ManagementRows)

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
			([self.channelMainProfileTab isEqualToString:@"gifts"]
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

- (NSString *)forumRowValue {
	if (!self.forumChat)
		return TGStr_PrivacySettings_PasscodeOff();
	if (!self.forumTopicsKnown)
		return TGStr_PrivacySettings_PasscodeOn();
	return TGStr_GroupInfo_TopicCount(self.forumTopicCount);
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

@end
