#import "TGProfileViewControllerInternal.h"
#import "TGProfileListBridge.h"
#import "TDError.h"
#import "TDLib.h"
#import "TGNotificationCatalog.h"
#import "TGListBackground.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGClient+ChatState.h"
#import "TGStickerDerivation.h"
#import "TGUserStatusDerivation.h"
#import "TGContactsService.h"
#import "TGProfilePermissionsController.h"
#import "TGProfileStatisticsController.h"
#import "TGProfileBoostsViewController.h"
#import "TGProfileCommonGroupsController.h"
#import "TGProfileLinkJoinsController.h"
#import "TGProfileDetailItem.h"
#import "TGProfileDetailItemBuilder.h"
#import "TGProfileDetailRowData.h"
#import "TGProfileDetailRowHeight.h"
#import "TGProfileButtonsRowData.h"
#import "TGProfileSectionMetrics.h"
#import "TGProfileStyle.h"
#import "TGTableScreen.h"
#import "TGUserDisplayNameStore.h"
#import "TGProfileService.h"
#import "TGStoryService.h"
#import "TGContactsService.h"
#import "TGFlattenContacts.h"
#import "TGFileDownloadService.h"
#import "TGSettingsService.h"
#import "TGChatService.h"
#import "TGTheme.h"
#import "TGLottieView.h"
#import "TGIcons.h"
#import "TGCallViewController.h"
#import "TGPopupMenu.h"
#import "TGActionSheet.h"
#import "TGForwardPicker.h"
#import "UIView+SafeTint.h"
#import "TGImageDecode.h"
#import "TGChatViewController.h"
#import "TGLazyFramework.h"
#import "TGEmoji.h"
#import "TGDateLabel.h"
#import "TGDateUtils.h"
#import "TGAlertView.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGHexColour.h"
#import "TDAudio.h"
#import "TDFile.h"
#import <AVFoundation/AVFoundation.h>
#import <AddressBook/AddressBook.h>
#import <ImageIO/ImageIO.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreText/CoreText.h>
#import "TGProfileViewControllerListCategories.h"

@implementation TGProfileViewController (Stories)

- (void)loadStoryPosting {
	__weak typeof(self) weakSelf = self;
	[TGProfileService chatsToPostStoriesWithCompletion:^(NSArray *chats, TDError *error) {
		if (error != nil)
			return;
		int64_t match = 0;
		for (id chat in chats) {
			if (![chat isKindOfClass:[NSDictionary class]])
				continue;
			int64_t identifier = TGProfileInt64(chat[@"id"]);
			if (!identifier)
				continue;
			if (identifier == weakSelf.chatId || (weakSelf.userId && identifier == weakSelf.userId)) {
				match = identifier;
				break;
			}
		}
		if (!match)
			return;
		weakSelf.storyChatId = match;
		weakSelf.canPostStory = YES;
		[weakSelf refreshScreen];
	}];
}

- (void)postStoryTapped {
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:nil
					  delegate:self
				   otherTitles:@[ TGStr_Common_TakePhoto(),
						   TGStr_Common_ChoosePhoto() ]
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 77;
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1) inView:self.view];
}

- (void)pickStoryPhotoFromCamera:(BOOL)camera {
	UIImagePickerControllerSourceType source = camera
		? UIImagePickerControllerSourceTypeCamera
		: UIImagePickerControllerSourceTypePhotoLibrary;
	if (![UIImagePickerController isSourceTypeAvailable:source]) {
		[self showToast:(camera ? TGStr_Toast_NoCamera()
						   : TGStr_Toast_NoPhotoLibrary())];
		return;
	}
	UIImagePickerController *picker = [[UIImagePickerController alloc] init];
	picker.sourceType = source;
	picker.allowsEditing = NO;
	picker.delegate = self;
	self.pickerMode = kPickerModeStory;
	[self presentViewController:picker animated:YES completion:nil];
}

- (void)askStoryPrivacy {
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGStr_Story_Context_Privacy()
					  delegate:self
				   otherTitles:@[ TGStr_Group_Setup_WhoCanSendMessages_Everyone(),
						   TGStr_PrivacySettings_LastSeenContacts(),
						   TGStr_PrivacySettings_LastSeenCloseFriends() ]
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 78;
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1) inView:self.view];
}

- (void)askStoryCaption {
	UIAlertView *caption = [[TGAlertView alloc]
			initWithTitle:nil
				  message:TGStr_Conversation_InputTextCaptionPlaceholder()
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_Stars_Transaction_Reaction_Post(), nil];
	caption.tag = 79;
	if ([caption respondsToSelector:@selector(setAlertViewStyle:)])
		caption.alertViewStyle = UIAlertViewStylePlainTextInput;
	[caption show];
}

- (void)postStoryWithCaption:(NSString *)caption {
	NSString *path = self.storyPath;
	if (!path.length || !self.storyChatId)
		return;
	self.storyPath = nil;
	[self showToast:TGStr_Story_Editor_Uploading()];
	__weak typeof(self) weakSelf = self;
	[TGStoryService
		postPhotoStoryAtPath:path
					  asChat:self.storyChatId
					 caption:(caption)
		privacy:(self.storyPrivacy ?: @"everyone")
		userIds:nil
		activePeriod:TGStoryPeriodDay
		areas:nil
				   toProfile:NO
				  progress:nil
				  completion:^(TDStory *story, TDError *error) {
					  BOOL posted = error == nil;
					  [weakSelf showToast:(posted
							  ? TGStr_Story_PostedToast()
							  : TGStr_Story_PostFailedToast())];
				  }];
}

@end
