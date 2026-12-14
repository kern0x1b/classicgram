#import "TDLib.h"
#import "TGGroupInfo.h"
#import "TGListBackground.h"
#import "TGBusinessOpenState.h"
#import "TGBusinessOpeningDay.h"
#import "TGProfileViewController.h"
#import "TGProfileViewControllerInternal.h"
#import "TGProfileButtonsCell.h"
#import "TGProfilePermissionsController.h"
#import "TGProfileStatisticsViewController.h"
#import "TGProfileBoostsViewController.h"
#import "TGProfileCommonGroupsController.h"
#import "TGProfileLinkJoinsController.h"
#import "TGSupergroupUsernamesViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGProfileService.h"
#import "TGContactsService.h"
#import "TGSecretChatService.h"
#import "TGFlattenContacts.h"
#import "TGFileDownloadService.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGPopupMenu.h"
#import "TGActionSheet.h"
#import "TGDirectMessagesViewController.h"
#import "TGDirectMessagesSettingsViewController.h"
#import "TGForwardPicker.h"
#import "UIView+SafeTint.h"
#import "TGImageDecode.h"
#import "TGGroupCallViewController.h"
#import "TGChatBackgroundViewController.h"
#import "TGChatThemeViewController.h"
#import "TGGroupMembersViewController.h"
#import "TGInviteLinksViewController.h"
#import "TGChatEventsViewController.h"
#import "TGChatViewController.h"
#import "TGContactsViewController.h"
#import "TGStoriesViewController.h"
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
#import "TGImageRender.h"
#import "TGProfileViewControllerDirectMessagesCategories.h"

@implementation TGProfileViewController (PhotoEditing)

- (void)pickChatPhoto {
	if (![UIImagePickerController isSourceTypeAvailable:
				UIImagePickerControllerSourceTypePhotoLibrary]) {
		[self showToast:TGStr_Toast_NoPhotoLibrary()];
		return;
	}
	UIImagePickerController *picker = [[UIImagePickerController alloc] init];
	picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
	picker.allowsEditing = YES;
	picker.delegate = self;
	self.pickerMode = kPickerModeChatPhoto;
	[self presentViewController:picker animated:YES completion:nil];
}

- (void)pickPersonalPhotoSuggesting:(BOOL)suggest {
	if (![UIImagePickerController isSourceTypeAvailable:
				UIImagePickerControllerSourceTypePhotoLibrary]) {
		[self showToast:TGStr_Toast_NoPhotoLibrary()];
		return;
	}
	UIImagePickerController *picker = [[UIImagePickerController alloc] init];
	picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;
	picker.allowsEditing = YES;
	picker.delegate = self;
	self.pickerMode = suggest ? kPickerModeSuggestPhoto : kPickerModePersonalPhoto;
	[self presentViewController:picker animated:YES completion:nil];
}

- (void)removeChatPhoto {
	__weak typeof(self) weakSelf = self;
	[TGProfileService removePhotoForChat:self.chatId completion:^(TDError *error) {
		if (!error)
			[weakSelf refreshScreen];
		[weakSelf showToast:(!error ? TGStr_Toast_PhotoRemoved() : TGStr_Toast_CouldNotRemovePhoto())];
	}];
}

- (void)removePersonalPhoto {
	if (!self.userId)
		return;
	__weak typeof(self) weakSelf = self;
	[TGContactsService removePersonalPhotoForUser:self.userId completion:^(TDError *error) {
		if (error == nil)
			weakSelf.personalPhoto = NO;
		[weakSelf showToast:(error == nil ? TGStr_Toast_PhotoRemoved() : TGStr_Toast_CouldNotRemovePhoto())];
	}];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
	self.pickerMode = kPickerModeChatPhoto;
	[self dismissViewControllerAnimated:YES completion:nil];
}

- (NSString *)writeJpegOf:(UIImage *)image maxSide:(CGFloat)maxSide named:(NSString *)name {
	CGFloat side = MAX(image.size.width, image.size.height);
	UIImage *scaled = image;
	if (side > maxSide || image.imageOrientation != UIImageOrientationUp) {
		CGFloat factor = MIN(1.0f, maxSide / side);
		CGSize target = CGSizeMake(floor(image.size.width * factor),
			floor(image.size.height * factor));
		scaled = TGRenderImage(target, YES, 1.0f, ^{
			[image drawInRect:CGRectMake(0, 0, target.width, target.height)];
		});
	}
	NSData *data = UIImageJPEGRepresentation(scaled, 0.87f);
	if (!data.length)
		return nil;
	NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:name];
	return [data writeToFile:path atomically:YES] ? path : nil;
}

- (void)imagePickerController:(UIImagePickerController *)picker
	didFinishPickingMediaWithInfo:(NSDictionary *)info {
	NSInteger mode = self.pickerMode;
	self.pickerMode = kPickerModeChatPhoto;
	[self dismissViewControllerAnimated:YES completion:nil];
	UIImage *image = info[UIImagePickerControllerEditedImage]
		?: info[UIImagePickerControllerOriginalImage];
	if (![image isKindOfClass:[UIImage class]])
		return;

	if (mode == kPickerModePersonalPhoto || mode == kPickerModeSuggestPhoto) {
		[self applyPickedPersonalPhoto:image
							   suggest:(mode == kPickerModeSuggestPhoto)];
		return;
	}

	if (mode == kPickerModeStory) {
		[self applyPickedStoryPhoto:image];
		return;
	}

	[self applyPickedChatPhoto:image];
}

- (void)applyPickedPersonalPhoto:(UIImage *)image suggest:(BOOL)suggest {
	if (!self.userId)
		return;
	NSString *personalPath = [self writeJpegOf:image maxSide:640.0f
										 named:@"personal-photo.jpg"];
	if (!personalPath) {
		[self showToast:TGStr_Toast_CouldNotPreparePhoto()];
		return;
	}
	__weak typeof(self) weakSelf = self;
	[TGContactsService setPersonalPhotoAtPath:personalPath
									  forUser:self.userId
									  suggest:suggest
								   completion:^(TDError *error) {
									   if (error == nil && !suggest) {
										   weakSelf.personalPhoto = YES;
										   [weakSelf refreshScreen];
									   }
									   if (error == nil)
										   [weakSelf showToast:(suggest ? TGStr_Toast_PhotoSuggested() : TGStr_Toast_PhotoSet())];
									   else
										   [weakSelf showToast:TGStr_Toast_CouldNotSetPhoto()];
								   }];
}

- (void)applyPickedStoryPhoto:(UIImage *)image {
	self.storyPath = [self writeJpegOf:image maxSide:720.0f named:@"story.jpg"];
	if (!self.storyPath) {
		[self showToast:TGStr_Toast_CouldNotPreparePhoto()];
		return;
	}
	[self askStoryPrivacy];
}

- (void)applyPickedChatPhoto:(UIImage *)image {
	if (!self.chatId)
		return;
	NSString *path = [self writeJpegOf:image maxSide:640.0f named:@"chat-photo.jpg"];
	if (!path)
		return;

	__weak typeof(self) weakSelf = self;
	[TGProfileService setPhotoAtPath:path forChat:self.chatId completion:^(TDError *error) {
		[weakSelf showToast:(!error ? TGStr_Toast_PhotoUpdated() : TGStr_Toast_CouldNotSetPhoto())];
		if (!error)
			[weakSelf refreshScreen];
	}];
}

@end
