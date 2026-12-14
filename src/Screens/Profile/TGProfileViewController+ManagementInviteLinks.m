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
#import "TGProfileViewController+ManagementInviteLinks.h"

@implementation TGProfileViewController (ManagementInviteLinks)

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

- (void)openLinkJoins {
	if (!self.primaryInviteLink.length || !self.navigationController)
		return;
	TGProfileLinkJoinsController *joins =
		[[TGProfileLinkJoinsController alloc] init];
	joins.chatId = self.chatId;
	joins.link = self.primaryInviteLink;
	[self.navigationController pushViewController:joins animated:YES];
}

@end
