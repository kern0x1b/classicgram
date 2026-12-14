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
	__weak typeof(self) weakSelf = self;
	NSMutableArray *actions = [NSMutableArray array];

	TGActionSheetAction *copy = [[TGActionSheetAction alloc] initWithTitle:TGStr_GroupInfo_InviteLink_CopyLink() action:nil type:TGActionSheetActionTypeGeneric];
	copy.handler = ^{
		TGProfileViewController *strongSelf = weakSelf;
		[UIPasteboard generalPasteboard].string = strongSelf.primaryInviteLink;
		[strongSelf showToast:TGStr_InviteLink_InviteLinkCopiedText()];
	};
	[actions addObject:copy];

	if (self.chatAdmin && self.primaryLinkJoinCount > 0) {
		TGActionSheetAction *joins = [[TGActionSheetAction alloc] initWithTitle:TGStr_Profile_WhoJoined() action:nil type:TGActionSheetActionTypeGeneric];
		joins.handler = ^{
			[weakSelf openLinkJoins];
		};
		[actions addObject:joins];
	}

	if (self.chatAdmin) {
		TGActionSheetAction *revoke = [[TGActionSheetAction alloc] initWithTitle:TGStr_GroupInfo_InviteLink_RevokeLink() action:nil type:TGActionSheetActionTypeDestructive];
		revoke.handler = ^{
			[weakSelf replacePrimaryInviteLink];
		};
		[actions addObject:revoke];
	}

	[actions addObject:[[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:nil type:TGActionSheetActionTypeCancel]];

	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:title actions:actions actionBlock:nil target:nil];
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
