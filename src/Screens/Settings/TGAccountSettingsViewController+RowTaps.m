#import "TGSnackbar.h"
#import "TGAccountDerivation.h"
#import "TGImageStaging.h"
#import "TDLib.h"
#import "TGGroupedCaption.h"
#import "TGListBackground.h"
#import "TGActionSheet.h"
#import "TGSettingValueText.h"
#import "TGFriendlyError.h"
#import "TGAccountSettingsViewController.h"
#import "TGAccountSettingsContent.h"
#import "TGAccountUsernamesViewController.h"
#import "TGImageDecode.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGNotificationCatalog.h"
#import "TGNotificationManager.h"
#import "TGEmoji.h"
#import "RootViewController.h"
#import "TGTheme.h"
#import "TGDeviceViewController.h"
#import "TGWebBrowserSettingsViewController.h"
#import "TGDevice.h"
#import "TGQRCodeViewController.h"
#import "TGProxyViewController.h"
#import "TGPrivacyViewController.h"
#import "TGColourViewController.h"
#import "TGEmojiStatusPickerViewController.h"
#import "TGPremiumViewController.h"
#import "TGClient+Premium.h"
#import "TGProfileAudioViewController.h"
#import "TGPrivacyViewController.h"
#import "TGTabBar.h"
#import "TGClient+ChatList.h"
#import "TGClient+Account.h"
#import "TGUserStatusDerivation.h"
#import "TGClient+Notifications.h"
#import "TGClient+Contacts.h"
#import "TGAccountInfoService.h"
#import "TGChatService.h"
#import "TGContactsService.h"
#import "TGSettingsService.h"
#import "TGCapabilities.h"
#import "TGAccountManager.h"
#import "TGPhoneFormat.h"
#import "TGIcons.h"
#import <QuartzCore/QuartzCore.h>
#import "UIView+SafeTint.h"
#import "TGAlertView.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGResendCountdown.h"
#import "TGImageRender.h"
#import "TGAccountSettingsViewControllerInternal.h"

@implementation TGAccountSettingsViewController (RowTaps)

- (void)nameTapped {
	UIAlertView *alert = [[TGAlertView alloc]
			initWithTitle:TGStr_EditProfile_Title()
				  message:nil
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_Common_Done(), nil];
	alert.alertViewStyle = UIAlertViewStylePlainTextInput;
	[alert textFieldAtIndex:0].text = [self accountName];
	alert.tag = 1;
	[alert show];
}

- (void)phoneTapped {
	[self beginChangeNumber];
}

- (void)usernameTapped {
	[self pushUsernamesScreen];
}

- (void)publicLinkTapped {
	if (!self.publicLink.length)
		return;
	TGQRCodeViewController *code = [[TGQRCodeViewController alloc]
		initWithLink:self.publicLink
			 caption:nil];
	if (self.navigationController)
		[self.navigationController pushViewController:code animated:YES];
	else
		[UIPasteboard generalPasteboard].string = self.publicLink;
}

- (void)photosTapped {
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGStr_Privacy_ProfilePhoto()
					  delegate:self
				   otherTitles:@[ TGStr_Media_ChooseFromGallery(),
					   TGStr_Privacy_ProfilePhoto_SetPublicPhoto(),
					   TGStr_Login_InfoDeletePhoto() ]
			  destructiveIndex:2
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 11;
	[self showSheet:sheet forRow:@"photos"];
}

- (void)birthdayTapped {
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGStr_Settings_Birthday()
					  delegate:self
				   otherTitles:@[ TGStr_Settings_Birthday_Add(),
					   TGStr_Settings_Birthday_Remove() ]
			  destructiveIndex:1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 12;
	[self showSheet:sheet forRow:@"birthday"];
}

- (void)personalChannelTapped {
	[self showPersonalChatSheet];
}

- (void)colourTapped {
	if (self.navigationController)
		[self.navigationController pushViewController:[[TGColourViewController alloc] init]
											 animated:YES];
}

- (void)emojiStatusTapped {
	if (!self.navigationController)
		return;
	UIViewController *destination = [TGSettingsService isPremiumAccount]
		? (UIViewController *)[[TGEmojiStatusPickerViewController alloc] init]
		: (UIViewController *)[[TGPremiumViewController alloc] init];
	[self.navigationController pushViewController:destination animated:YES];
}

- (void)profileMusicTapped {
	if (self.navigationController)
		[self.navigationController pushViewController:
				[[TGProfileAudioViewController alloc] init]
											 animated:YES];
}

- (void)loginEmailTapped {
	[self askForEmailWithTitle:TGStr_PrivacySettings_LoginEmail() tag:4];
}

- (void)verifyEmailTapped {
	[self askForEmailWithTitle:TGStr_LoginEmail_Title() tag:6];
}

- (void)pushUsernamesScreen {
	if (!self.usernames) {
		[[[TGAlertView alloc] initWithTitle:nil message:TGStr_Error_UnreadableData() cancelButtonTitle:TGStr_Common_OK()
							  okButtonTitle:nil completionBlock:nil] show];
		return;
	}
	TGAccountUsernamesViewController *screen = [[TGAccountUsernamesViewController alloc]
		initWithActiveUsernames:self.usernames.activeUsernames
			  disabledUsernames:self.usernames.disabledUsernames
			   editableUsername:self.usernames.editableUsername];
	__weak typeof(self) weakSelf = self;
	screen.onChanged = ^(NSArray *newActive, NSArray *newDisabled) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.usernames = TGAccountUsernamesWithLists(strongSelf.usernames, newActive, newDisabled);
		[strongSelf refreshScreen];
	};
	if (self.navigationController)
		[self.navigationController pushViewController:screen animated:YES];
}

@end
