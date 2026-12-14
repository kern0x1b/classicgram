#import "TDLib.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGAssetPicker.h"
#import "TGChatService.h"
#import "TGChatViewController.h"
#import "TGChatViewControllerInternal.h"
#import "TGClient+AiWriting.h"
#import "TGClient+ChatList.h"
#import "TGClient+ChatState.h"
#import "TGClient+Groups.h"
#import "TGClient+MessageContent.h"
#import "TGClient+Messages.h"
#import "TGClient+Network.h"
#import "TGClient+Notifications.h"
#import "TGClient+Premium.h"
#import "TGClient+SecretChats.h"
#import "TGClient+TDSenders.h"
#import "TGClient+Translation.h"
#import "TGClient.h"
#import "TGContactsService.h"
#import "TGFlattenTranslationAnswer.h"
#import "TGForwardChunking.h"
#import "TGForwardPicker.h"
#import "TGFriendlyError.h"
#import "TGGroupService.h"
#import "TGGroupsDerivation.h"
#import "TGImageStaging.h"
#import "TGLazyFramework.h"
#import "TGLiveLocationExpiry.h"
#import "TGLiveLocationFix.h"
#import "TGLocalization.h"
#import "TGMediaSendPreviewViewController.h"
#import "TGMessageActionsSheet.h"
#import "TGMessageMedia.h"
#import "TGMessageModel.h"
#import "TGMessageService.h"
#import "TGNetworkDerivation.h"
#import "TGPopupMenu.h"
#import "TGProfileService.h"
#import "TGQuotePickerViewController.h"
#import "TGReactionPickerView.h"
#import "TGRichText.h"
#import "TGSeenByViewController.h"
#import "TGSettingsService.h"
#import "TGSnackbar.h"
#import "TGStickerCatalogService.h"
#import "TGStrings.h"
#import "TGTextSelectionOverlay.h"
#import "TGTheme.h"
#import "TGTranslationLanguageCode.h"
#import "TGTranslationResponseStaleness.h"
#import <AssetsLibrary/AssetsLibrary.h>
#import <MediaPlayer/MediaPlayer.h>
#import <MobileCoreServices/MobileCoreServices.h>
#import <float.h>

@implementation TGChatViewController (Camera)
- (void)takePhoto {
	if (![self cameraAvailable] || self.postingBlocked)
		return;

	if ([TGAVClass(AVCaptureDevice) respondsToSelector:@selector(authorizationStatusForMediaType:)]) {
		AVAuthorizationStatus status =
			[TGAVClass(AVCaptureDevice) authorizationStatusForMediaType:TGAVString(AVMediaTypeVideo)];
		if (status == AVAuthorizationStatusDenied || status == AVAuthorizationStatusRestricted) {
			[self showAlertTitle:@"" message:TGStr_AccessDenied_Camera()];
			return;
		}
		if (status == AVAuthorizationStatusNotDetermined) {
			__weak typeof(self) weakSelf = self;
			Class captureDeviceClass = TGAVClass(AVCaptureDevice);
			[captureDeviceClass requestAccessForMediaType:TGAVString(AVMediaTypeVideo)
										 completionHandler:^(BOOL granted) {
				dispatch_async(dispatch_get_main_queue(), ^{
					TGChatViewController *strongSelf = weakSelf;
					if (!strongSelf)
						return;
					if (granted)
						[strongSelf takePhoto];
					else
						[strongSelf showAlertTitle:@"" message:TGStr_AccessDenied_Camera()];
				});
			}];
			return;
		}
	}

	UIImagePickerController *picker = [[UIImagePickerController alloc] init];
	picker.sourceType = UIImagePickerControllerSourceTypeCamera;
	picker.mediaTypes = @[ (NSString *)kUTTypeImage ];
	picker.delegate = self;
	[self presentViewController:picker animated:YES completion:nil];
}

- (void)stageImageForSending:(UIImage *)image completion:(void (^)(NSString *path))completion {
	if (!image)
		return;
	NSString *name = [NSString stringWithFormat:@"outgoing-%.0f.jpg",
		[[NSDate date] timeIntervalSince1970] * 1000];
	NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:name];
	TGStageEncodedFile(^NSData * {
		return UIImageJPEGRepresentation(image, 0.85f);
	}, path, ^(NSString *staged) {
		if (staged)
			completion(staged);
	});
}

- (void)pastePhoto {
	if (self.postingBlocked)
		return;
	UIImage *image = [self pasteboardImage];
	if (!image)
		return;
	[self presentSendPreviewForImage:image videoPath:nil videoDuration:0 videoSize:CGSizeZero];
}

- (void (^)(TDMessage *_Nullable message, TDError *_Nullable error))mediaSendFailureCompletionWithText:(NSString *)text {
	return [self mediaSendCompletionWithText:text afterSend:nil];
}

- (void (^)(TDMessage *_Nullable message, TDError *_Nullable error))mediaSendCompletionWithText:(NSString *)text afterSend:(void (^)(TGChatViewController *chat))afterSend {
	__weak typeof(self) weakSelf = self;
	return ^(__unused TDMessage *message, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error)
			[TGSnackbar showInView:strongSelf.view text:text seconds:3 onCommit:nil];
		if (afterSend)
			afterSend(strongSelf);
	};
}

- (void)imagePickerController:(UIImagePickerController *)picker
	didFinishPickingMediaWithInfo:(NSDictionary *)info {
	[picker dismissViewControllerAnimated:YES completion:nil];

	NSURL *movie = info[UIImagePickerControllerMediaURL];
	if (self.attachMode.length) {
		[self handleAttachPickOfMovie:movie.path
								image:info[UIImagePickerControllerOriginalImage]
							 assetURL:info[UIImagePickerControllerReferenceURL]];
		return;
	}
	if (movie) {
		AVURLAsset *source = [TGAVClass(AVURLAsset) URLAssetWithURL:movie options:nil];
		AVAssetTrack *track = [[source tracksWithMediaType:TGAVString(AVMediaTypeVideo)] firstObject];
		CGSize natural = CGSizeApplyAffineTransform(track.naturalSize, track.preferredTransform);
		[self presentSendPreviewForImage:nil
								videoPath:movie.path
							videoDuration:CMTimeGetSeconds(source.duration)
								videoSize:CGSizeMake(fabs(natural.width), fabs(natural.height))];
		return;
	}

	UIImage *image = info[UIImagePickerControllerOriginalImage];
	if (!image)
		return;

	[self presentSendPreviewForImage:image videoPath:nil videoDuration:0 videoSize:CGSizeZero];
}

- (void)presentSendPreviewForImage:(UIImage *)image
						  videoPath:(NSString *)videoPath
					  videoDuration:(NSTimeInterval)videoDuration
						  videoSize:(CGSize)videoSize {
	BOOL wantedOnce = self.sendMediaOnce;
	NSInteger wantedTimer = self.pendingSelfDestructSeconds;
	self.sendMediaOnce = NO;
	self.pendingSelfDestructSeconds = 0;

	NSString *typed = [self.input.text stringByTrimmingCharactersInSet:
			[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (typed.length)
		self.input.text = @"";

	TGMediaSendPreviewViewController *preview = [[TGMediaSendPreviewViewController alloc] init];
	preview.image = image;
	preview.videoPath = videoPath;
	preview.videoDuration = videoDuration;
	preview.videoSize = videoSize;
	preview.allowsSendOnce = [self allowsViewOnceMedia];
	preview.initialSendOnce = wantedOnce && preview.allowsSendOnce;
	preview.initialCaption = typed;

	__weak typeof(self) weakSelf = self;
	preview.onSend = ^(NSString *caption, BOOL sendOnce, BOOL spoiler, BOOL silent) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf || strongSelf.postingBlocked)
			return;
		if ([strongSelf blockSendForSlowMode])
			return;
		NSInteger destruct = sendOnce ? kSelfDestructViewOnce : wantedTimer;
		NSDictionary *baseSendOptions = [strongSelf sendOptionsDictionary];
		NSMutableDictionary *sendOptions = baseSendOptions ? [baseSendOptions mutableCopy] : [NSMutableDictionary dictionary];
		if (silent)
			sendOptions[@"silent"] = @YES;
		if (sendOptions.count == 0)
			sendOptions = nil;
		if (videoPath.length) {
			[TGMessageService sendChatAction:@"uploadingVideo" toChat:strongSelf.chatId thread:strongSelf.threadId];
			[TGMessageService sendVideoAtPath:videoPath
									   toChat:strongSelf.chatId
									   thread:strongSelf.threadId
					  directMessagesTopic:strongSelf.directMessagesTopicId
								  replyTo:strongSelf.replyToId
								  caption:caption
								 duration:(NSInteger)videoDuration
									width:(NSInteger)videoSize.width
								   height:(NSInteger)videoSize.height
								  spoiler:spoiler
					  selfDestructSeconds:destruct
								  options:sendOptions
							   completion:[strongSelf mediaSendCompletionWithText:TGStr_Toast_CouldNotSendMessage() afterSend:^(TGChatViewController *chat) {
								   [TGMessageService sendChatAction:@"cancel" toChat:chat.chatId thread:chat.threadId];
							   }]];
			[strongSelf clearComposeState];
			return;
		}
		__typeof__(strongSelf.chatId) chatId = strongSelf.chatId;
		__typeof__(strongSelf.threadId) threadId = strongSelf.threadId;
		__typeof__(strongSelf.directMessagesTopicId) topicId = strongSelf.directMessagesTopicId;
		__typeof__(strongSelf.replyToId) replyToId = strongSelf.replyToId;
		void (^sent)(TDMessage *, TDError *) =
			[strongSelf mediaSendCompletionWithText:TGStr_Toast_CouldNotSendPhotos() afterSend:^(TGChatViewController *chat) {
				[TGMessageService sendChatAction:@"cancel" toChat:chat.chatId thread:chat.threadId];
				[chat reload];
			}];
		[strongSelf clearComposeState];
		[strongSelf stageImageForSending:image completion:^(NSString *path) {
			[TGMessageService sendChatAction:@"uploadingPhoto" toChat:chatId thread:threadId];
			[TGMessageService sendPhotoAtPath:path
									   toChat:chatId
									   thread:threadId
						  directMessagesTopic:topicId
									  replyTo:replyToId
									  caption:caption
									  spoiler:spoiler
						  selfDestructSeconds:destruct
									  options:sendOptions
								   completion:sent];
		}];
	};
	if (videoPath.length) {
		preview.onCancel = ^{
			[[NSFileManager defaultManager] removeItemAtPath:videoPath error:nil];
		};
	}
	[self.navigationController pushViewController:preview animated:YES];
}

- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker {
	self.attachMode = nil;
	[picker dismissViewControllerAnimated:YES completion:nil];
}
@end
