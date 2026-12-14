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
		self.pickingPublicPhoto = (index == 1);
		UIImagePickerController *picker = [[UIImagePickerController alloc] init];
		picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
		picker.delegate = self;
		picker.allowsEditing = YES;
		[self showPicker:picker];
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

- (void)showPicker:(UIImagePickerController *)picker {
	if (UI_USER_INTERFACE_IDIOM() != UIUserInterfaceIdiomPad || picker.sourceType == UIImagePickerControllerSourceTypeCamera) {
		[self presentViewController:picker animated:YES completion:nil];
		return;
	}
	[self dismissPickerPopover];
	UIPopoverController *popover =
		[[UIPopoverController alloc] initWithContentViewController:picker];
	self.pickerPopover = popover;
	[popover presentPopoverFromRect:[self anchorRectForRowWithIdentifier:@"photos"]
							 inView:self.tableView
		   permittedArrowDirections:UIPopoverArrowDirectionAny
						   animated:YES];
}

- (BOOL)dismissPickerPopover {
	if (!self.pickerPopover)
		return NO;
	[self.pickerPopover dismissPopoverAnimated:YES];
	self.pickerPopover = nil;
	return YES;
}

- (void)imagePickerController:(UIImagePickerController *)picker
	didFinishPickingMediaWithInfo:(NSDictionary *)info {
	if (![self dismissPickerPopover])
		[picker dismissViewControllerAnimated:YES completion:nil];
	UIImage *image = info[UIImagePickerControllerEditedImage];
	if (!image)
		image = info[UIImagePickerControllerOriginalImage];
	if (!image)
		return;

	BOOL asPublic = self.pickingPublicPhoto;
	self.pickingPublicPhoto = NO;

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

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
	self.pickingPublicPhoto = NO;
	if (![self dismissPickerPopover])
		[picker dismissViewControllerAnimated:YES completion:nil];
}

@end
