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

@implementation TGAccountSettingsViewController (PhoneNumber)

- (void)beginChangeNumber {
	__weak typeof(self) weakSelf = self;
	[TGAccountInfoService callingCodePrefillWithCompletion:^(NSString *prefill, TDError *error) {
		if (error) {
			[weakSelf reportResult:NO title:TGStr_Settings_PhoneNumber() success:nil failure:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())];
			return;
		}
		[weakSelf askForNewNumberPrefilled:prefill];
	}];
}

- (void)stopNumberCodeCountdown {
	[self.numberCodeResendCountdown stop];
	self.numberCodeResendCountdown = nil;
	self.numberCodeResendSeconds = 0;
}

- (void)beginNumberCodeCountdownWithSeconds:(NSInteger)seconds {
	[self.numberCodeResendCountdown stop];
	self.numberCodeResendCountdown = nil;
	self.numberCodeResendSeconds = seconds > 0 ? seconds : 0;
	if (seconds <= 0)
		return;
	__weak typeof(self) weakSelf = self;
	TGResendCountdown *countdown = [[TGResendCountdown alloc] init];
	countdown.onTick = ^(NSInteger secondsRemaining) {
		weakSelf.numberCodeResendSeconds = secondsRemaining;
	};
	countdown.onFinished = ^{
		weakSelf.numberCodeResendSeconds = 0;
	};
	self.numberCodeResendCountdown = countdown;
	[countdown startWithSeconds:seconds];
}

@end
