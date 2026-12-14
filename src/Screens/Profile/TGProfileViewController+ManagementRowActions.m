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
#import "TGProfileViewController+ManagementRowActions.h"

@implementation TGProfileViewController (ManagementRowActions)

- (void)openChatId:(int64_t)chatId title:(NSString *)title {
	if (!chatId)
		return;
	TGChatViewController *chat = [[TGChatViewController alloc] init];
	chat.chatId = chatId;
	chat.chatTitle = title;
	[self.navigationController pushViewController:chat animated:YES];
}

- (void)openManageAction:(TGProfileManageRow)action {
	NSUInteger row = [self.manageRows indexOfObjectPassingTest:^BOOL(NSArray *item, NSUInteger index, BOOL *stop) {
		return item.count > 1 && [item[1] integerValue] == action;
	}];
	if (row != NSNotFound)
		[self openManageRow:(NSInteger)row];
}

- (void)openManageRow:(NSInteger)row {
	if (row < 0 || row >= (NSInteger)self.manageRows.count)
		return;
	TGProfileManageRow key = [self.manageRows[row][1] integerValue];
	UINavigationController *navigation = self.navigationController;

	switch (key) {
		case TGProfileManageRowMembers:
		case TGProfileManageRowAdmins:
			[self pushGroupMembersInto:navigation
						   adminsFirst:key == TGProfileManageRowAdmins];
			return;
		case TGProfileManageRowSimilar:
			[self showSimilarChannels];
			return;
		case TGProfileManageRowInviteLinks:
			[self pushInviteLinksInto:navigation];
			return;
		case TGProfileManageRowVideoChat:
			[self pushGroupCallInto:navigation];
			return;
		case TGProfileManageRowAdminLog:
			[self pushChatEventsInto:navigation];
			return;
		case TGProfileManageRowTitle:
			[self promptForChatTitle];
			return;
		case TGProfileManageRowPhoto:
			[self showChatPhotoActions];
			return;
		case TGProfileManageRowDescription:
			[self promptForChatDescription];
			return;
		case TGProfileManageRowStickers:
			[self promptForStickerSet];
			return;
		case TGProfileManageRowUpgrade:
			[self confirmUpgradeToSupergroup];
			return;
		case TGProfileManageRowBroadcast:
			[self confirmConvertToBroadcast];
			return;
		case TGProfileManageRowTopics:
			[self confirmForumModeChange];
			return;
		case TGProfileManageRowSignatures:
		case TGProfileManageRowAuthors:
			[self toggleSignatures:key == TGProfileManageRowAuthors];
			return;
		case TGProfileManageRowHistory:
			[self showChatHistoryActions];
			return;
		case TGProfileManageRowHideMembers:
			[self toggleHiddenMembers];
			return;
		case TGProfileManageRowAntiSpam:
			[self toggleAntiSpam];
			return;
		case TGProfileManageRowProtected:
			[self toggleProtectedContent];
			return;
		case TGProfileManageRowJoinRequests:
			[self pushInviteLinksInto:navigation];
			return;
		case TGProfileManageRowDiscussion:
			[self openDiscussionGroup];
			return;
		case TGProfileManageRowStatistics:
			[self pushStatisticsInto:navigation];
			return;
		case TGProfileManageRowBoosts:
			[self pushBoostsInto:navigation];
			return;
		case TGProfileManageRowPermissions:
			[self pushPermissionsInto:navigation];
			return;
		case TGProfileManageRowSlowMode:
			[self showSlowModeActions];
			return;
		case TGProfileManageRowDirectMessages:
			[self openOrToggleDirectMessagesGroup];
			return;
		case TGProfileManageRowAutoTranslate:
			[self toggleAutomaticTranslation];
			return;
		case TGProfileManageRowUnrestrictBoosters:
			[self showUnrestrictBoostActions];
			return;
		case TGProfileManageRowProfileTab:
			[self showChannelMainProfileTabActions];
			return;
		case TGProfileManageRowUsernames:
			[self pushUsernamesInto:navigation];
			return;
		case TGProfileManageRowChatColour:
			[navigation pushViewController:
					[[TGColourViewController alloc] initForChat:self.chatId]
								  animated:YES];
			return;
		case TGProfileManageRowEmojiStatus:
			[navigation pushViewController:
					[[TGEmojiStatusPickerViewController alloc] initForChat:self.chatId]
								  animated:YES];
			return;
		case TGProfileManageRowViewAsTopics:
			return;
	}
}

@end
