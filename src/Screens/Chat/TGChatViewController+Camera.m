#import "TGChatViewController.h"
#import "TGMessageModel.h"
#import "TGChatViewControllerInternal.h"
#import "TGClient.h"
#import "TGClient+Messages.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGRichText.h"
#import "TGTheme.h"
#import "TGSnackbar.h"
#import "TGActionSheet.h"
#import "TGPopupMenu.h"
#import "TGForwardPicker.h"
#import "TGFriendlyError.h"
#import "TGClient+MessageContent.h"
#import "TGMessageService.h"
#import "TGReactionPickerView.h"
#import "TGMessageActionsSheet.h"
#import "TGTextSelectionOverlay.h"
#import "TGQuotePickerViewController.h"
#import "TGAlertView.h"
#import <MobileCoreServices/MobileCoreServices.h>
#import <MediaPlayer/MediaPlayer.h>
#import <AssetsLibrary/AssetsLibrary.h>
#import "TGLazyFramework.h"
#import "TGAssetPicker.h"
#import "TGImageStaging.h"
#import "TGMediaSendPreviewViewController.h"
#import "TGLiveLocationExpiry.h"
#import <float.h>
#import "TGLiveLocationFix.h"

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
	__weak typeof(self) weakSelf = self;
	return ^(__unused TDMessage *message, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!error || !strongSelf)
			return;
		[TGSnackbar showInView:strongSelf.view text:text seconds:3 onCommit:nil];
	};
}

- (void)sendPendingPastedImage {
	UIImage *image = self.pendingPastedImage;
	self.pendingPastedImage = nil;
	if (self.postingBlocked)
		return;
	if ([self blockSendForSlowMode])
		return;
	if (self.composeMode == TGComposeModeEdit) {
		[TGSnackbar showInView:self.view
						   text:TGStr_Toast_CantAttachWhileEditing()
						seconds:3
					   onCommit:nil];
		return;
	}
	__typeof__(self.chatId) chatId = self.chatId;
	__typeof__(self.threadId) threadId = self.threadId;
	__typeof__(self.directMessagesTopicId) topicId = self.directMessagesTopicId;
	__typeof__(self.replyToId) replyToId = self.replyToId;
	NSInteger destruct = [self mediaSelfDestruct];
	NSDictionary *options = [self sendOptionsDictionary];
	void (^sent)(TDMessage *, TDError *) =
		[self mediaSendFailureCompletionWithText:TGStr_Toast_CouldNotSendPhotos()];
	[self clearMediaSelfDestruct];
	[self clearComposeState];
	[self stageImageForSending:image completion:^(NSString *path) {
		[TGMessageService sendChatAction:@"uploadingPhoto" toChat:chatId thread:threadId];
		[TGMessageService sendPhotoAtPath:path
								   toChat:chatId
								   thread:threadId
					  directMessagesTopic:topicId
								  replyTo:replyToId
								  caption:@""
								  spoiler:NO
					  selfDestructSeconds:destruct
								  options:options
							   completion:sent];
		dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kDeferredActionDelay * NSEC_PER_SEC)),
			dispatch_get_main_queue(), ^{
				[TGMessageService sendChatAction:@"cancel" toChat:chatId thread:threadId];
				[self reload];
			});
	}];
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
							   completion:[strongSelf mediaSendFailureCompletionWithText:TGStr_Toast_CouldNotSendMessage()]];
			[strongSelf clearComposeState];
			dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kDeferredActionDelay * NSEC_PER_SEC)),
				dispatch_get_main_queue(), ^{
					[TGMessageService sendChatAction:@"cancel" toChat:strongSelf.chatId thread:strongSelf.threadId];
				});
			return;
		}
		__typeof__(strongSelf.chatId) chatId = strongSelf.chatId;
		__typeof__(strongSelf.threadId) threadId = strongSelf.threadId;
		__typeof__(strongSelf.directMessagesTopicId) topicId = strongSelf.directMessagesTopicId;
		__typeof__(strongSelf.replyToId) replyToId = strongSelf.replyToId;
		void (^sent)(TDMessage *, TDError *) =
			[strongSelf mediaSendFailureCompletionWithText:TGStr_Toast_CouldNotSendPhotos()];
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
			dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kDeferredActionDelay * NSEC_PER_SEC)),
				dispatch_get_main_queue(), ^{
					[TGMessageService sendChatAction:@"cancel" toChat:chatId thread:threadId];
					[strongSelf reload];
				});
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
