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
#import "TGImagePresenter.h"
#import "TGAccountSettingsViewControllerInternal.h"

@implementation TGAccountSettingsViewController (ProfilePhoto)

- (void)handleProfilePhotoSheetAtIndex:(NSInteger)index {
	__weak typeof(self) weakSelf = self;
	if (index == 0 || index == 1) {
		if (![UIImagePickerController isSourceTypeAvailable:
					UIImagePickerControllerSourceTypePhotoLibrary]) {
			[self reportResult:NO title:TGStr_Privacy_ProfilePhoto() success:nil
					   failure:TGStr_Chat_ThereIsNoPhotoLibraryOn()];
			return;
		}
		BOOL asPublic = (index == 1);
		[TGImagePresenter presentPickerFrom:self sourceType:UIImagePickerControllerSourceTypePhotoLibrary mediaTypes:nil allowsEditing:YES
								 anchorRect:[self rectForRowWithIdentifier:@"photos"] inView:self.tableView
								 completion:^(NSDictionary *info) {
			[weakSelf handlePickedProfilePhotoInfo:info asPublic:asPublic];
		}];
		return;
	}
	if (!self.photos.count) {
		[self reportResult:NO title:TGStr_Privacy_ProfilePhoto() success:nil
				   failure:TGStr_Settings_ThereIsNoProfilePhotoToRemove()];
		return;
	}
	long long currentPhotoId = self.photos.firstObject.identifier;
	[TGAccountInfoService deleteProfilePhotoWithProfilePhotoId:currentPhotoId completion:^(__unused TDOk *ok, TDError *error) {
		if (!error)
			[weakSelf reload];
		else
			[weakSelf reportResult:NO title:TGStr_Privacy_ProfilePhoto() success:nil
						   failure:TGStr_Settings_ThePhotoCouldNotBeRemoved()];
	}];
}

- (void)handlePickedProfilePhotoInfo:(NSDictionary *)info asPublic:(BOOL)asPublic {
	UIImage *image = info[UIImagePickerControllerEditedImage];
	if (!image)
		image = info[UIImagePickerControllerOriginalImage];
	if (!image)
		return;

	NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:
		[NSString stringWithFormat:@"tg-profile-photo-%@.jpg", [[NSUUID UUID] UUIDString]]];
	TGStageEncodedFile(^NSData * {
		CGSize size = image.size;
		CGFloat limit = 640.0f;
		CGFloat scale = MIN(1.0f, MIN(limit / MAX(size.width, 1.0f), limit / MAX(size.height, 1.0f)));
		UIImage *sized = image;
		if (scale < 1.0f || image.imageOrientation != UIImageOrientationUp) {
			CGSize target = CGSizeMake(floor(size.width * scale),
				floor(size.height * scale));
			sized = TGRenderImage(target, YES, 1.0f, ^{
				[image drawInRect:CGRectMake(0, 0, target.width, target.height)];
			}) ?: image;
		}
		return UIImageJPEGRepresentation(sized, 0.8f);
	}, path, ^(NSString *staged) {
		if (!staged) {
			[self reportResult:NO title:TGStr_Privacy_ProfilePhoto() success:nil
					   failure:TGStr_Settings_ThePictureCouldNotBePrepared()];
			return;
		}

		__weak typeof(self) weakSelf = self;
		[TGAccountInfoService setProfilePhotoAtPath:staged public:asPublic completion:^(TDError *error) {
			[[NSFileManager defaultManager] removeItemAtPath:staged error:NULL];
			if (error) {
				[weakSelf reportResult:NO title:TGStr_Privacy_ProfilePhoto() success:nil
							   failure:TGStr_Settings_TelegramWouldNotTakeThatPicture()];
				return;
			}
			[weakSelf reload];
			if (asPublic)
				[weakSelf reportResult:YES title:TGStr_UserInfo_PublicPhoto()
							   success:TGStr_Privacy_ProfilePhoto_PublicPhotoInfo()
							   failure:nil];
		}];
	});
}

@end
