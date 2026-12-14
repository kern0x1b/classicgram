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

@end
