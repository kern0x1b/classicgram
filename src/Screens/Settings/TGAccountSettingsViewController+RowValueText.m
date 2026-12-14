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

@implementation TGAccountSettingsViewController (RowValueText)

- (NSString *)accountName {
	NSString *first = self.account.firstName;
	NSString *last = self.account.lastName;
	return last.length ? [NSString stringWithFormat:@"%@ %@", first, last] : first;
}

- (NSString *)nameText {
	NSString *name = [self accountName];
	return name.length ? name : @"...";
}

- (NSString *)phoneText {
	return self.phoneDetail.length ? self.phoneDetail : @"...";
}

- (NSString *)usernameText {
	if (!self.usernames)
		return @"...";
	NSString *editable = self.usernames.editableUsername;
	NSArray<NSString *> *active = self.usernames.activeUsernames;
	if (!editable.length && !active.count)
		return TGStr_Stickers_SuggestNone();
	NSString *head = editable.length ? [NSString stringWithFormat:@"@%@", editable]
									 : [NSString stringWithFormat:@"@%@", active[0]];
	if (active.count > 1)
		return [NSString stringWithFormat:@"%@ +%lu", head,
			(unsigned long)(active.count - 1)];
	return head;
}

- (NSString *)publicLinkText {
	if (!self.publicLink.length)
		return @"...";
	if (self.publicLinkExpiry > 0)
		return TGStr_InviteLink_ExpiresIn([NSString stringWithFormat:@"%ld min", (long)(self.publicLinkExpiry / 60)]);
	return self.publicLink;
}

- (NSString *)photosText {
	return TGSettingValueText(self.photosLoaded, self.photosFailed,
			[NSString stringWithFormat:@"%lu", (unsigned long)self.photos.count]);
}

- (NSString *)birthdayText {
	return self.birthdayValue.length ? self.birthdayValue : TGStr_AutoDownloadSettings_NotSet();
}

- (NSString *)personalChannelText {
	return self.personalChatTitle.length ? self.personalChatTitle : TGStr_Stickers_SuggestNone();
}

- (NSString *)colourText {
	return self.colourDetail.length ? self.colourDetail : @"...";
}

- (NSString *)emojiStatusText {
	return self.emojiStatusDetail.length ? self.emojiStatusDetail : @"...";
}

@end
