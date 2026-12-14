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

@implementation TGAccountSettingsViewController

- (instancetype)init {
	self = [super init];
	if (self)
		self.bridge = self;
	return self;
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	completion(nil);
}

- (TGAccountSettingsContent *)content {
	TGAccountSettingsContent *content = [[TGAccountSettingsContent alloc] init];
	content.nameText = [self nameText];
	content.phoneText = [self phoneText];
	content.usernameText = [self usernameText];
	content.publicLinkText = [self publicLinkText];
	content.photosText = [self photosText];
	content.birthdayText = [self birthdayText];
	content.personalChannelText = [self personalChannelText];
	content.colourText = [self colourText];
	content.emojiStatusText = [self emojiStatusText];
	return content;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self reload];

	__weak typeof(self) weakSelf = self;
	self.userProfileObserverToken = [TGUserProfileDidChange observeOnMainQueue:^(TGUserProfileDidChangePayload *payload) {
		TGAccountSettingsViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		int64_t myUserId = [[TGSettingsService me][@"id"] longLongValue];
		if (!myUserId || payload.userId != myUserId)
			return;
		[strongSelf reloadEmojiStatus];
	}];
}

- (void)dealloc {
	[_numberCodeResendCountdown stop];
	if (_userProfileObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_userProfileObserverToken];
}

@end
