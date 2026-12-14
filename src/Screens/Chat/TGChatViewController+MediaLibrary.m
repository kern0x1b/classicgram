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

@implementation TGChatViewController (MediaLibrary)

- (void)pickMusic {
	if (self.postingBlocked)
		return;
	MPMediaPickerController *picker = [[TGMPClass(MPMediaPickerController) alloc]
		initWithMediaTypes:MPMediaTypeMusic];
	picker.delegate = self;
	picker.allowsPickingMultipleItems = NO;
	[self presentViewController:picker animated:YES completion:nil];
}

- (void)mediaPicker:(MPMediaPickerController *)mediaPicker
	didPickMediaItems:(MPMediaItemCollection *)collection {
	[mediaPicker dismissViewControllerAnimated:YES completion:nil];

	MPMediaItem *item = [collection.items firstObject];
	NSURL *asset = [item valueForProperty:TGMPString(MPMediaItemPropertyAssetURL)];
	if (!asset) {
		[self showAlertTitle:@"" message:TGStr_Chat_ThisTrackCannotBeSent()];
		return;
	}

	NSString *title = [item valueForProperty:TGMPString(MPMediaItemPropertyTitle)];
	NSString *performer = [item valueForProperty:TGMPString(MPMediaItemPropertyArtist)];
	NSNumber *seconds = [item valueForProperty:TGMPString(MPMediaItemPropertyPlaybackDuration)];

	AVURLAsset *source = [TGAVClass(AVURLAsset) URLAssetWithURL:asset options:nil];
	AVAssetExportSession *export = [[TGAVClass(AVAssetExportSession) alloc]
		initWithAsset:source
		   presetName:TGAVString(AVAssetExportPresetAppleM4A)];
	if (!export) {
		[self showAlertTitle:@"" message:TGStr_Chat_ThisTrackCannotBeSent()];
		return;
	}

	NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:
			[NSString stringWithFormat:@"music-%.0f.m4a",
				[[NSDate date] timeIntervalSince1970] * 1000]];
	export.outputURL = [NSURL fileURLWithPath:path];
	export.outputFileType = TGAVString(AVFileTypeAppleM4A);

	__weak typeof(self) weakSelf = self;
	[export exportAsynchronouslyWithCompletionHandler:^{
		AVAssetExportSessionStatus status = export.status;
		dispatch_async(dispatch_get_main_queue(), ^{
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (status != AVAssetExportSessionStatusCompleted) {
				[strongSelf showAlertTitle:@"" message:TGStr_Chat_ThisTrackCannotBeSent()];
				return;
			}
			[TGMessageService sendAudioAtPath:path
									   toChat:strongSelf.chatId
									   thread:strongSelf.threadId
					  directMessagesTopic:strongSelf.directMessagesTopicId
								  replyTo:strongSelf.replyToId
									title:title
								performer:performer
								 duration:(NSInteger)[seconds doubleValue]
								  caption:@""
								  options:[strongSelf sendOptionsDictionary]
							   completion:[strongSelf mediaSendFailureCompletionWithText:TGStr_Toast_CouldNotSendMessage()]];
			[strongSelf clearComposeState];
			dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kDeferredActionDelay * NSEC_PER_SEC)),
				dispatch_get_main_queue(), ^{ [strongSelf reload]; });
		});
	}];
}

- (void)mediaPickerDidCancel:(MPMediaPickerController *)mediaPicker {
	[mediaPicker dismissViewControllerAnimated:YES completion:nil];
}

- (void)pickMedia {
	if (![UIImagePickerController isSourceTypeAvailable:
				UIImagePickerControllerSourceTypePhotoLibrary])
		return;

	UIImagePickerController *picker = [[UIImagePickerController alloc] init];
	picker.sourceType = UIImagePickerControllerSourceTypePhotoLibrary;

	picker.mediaTypes = @[ (NSString *)kUTTypeImage, (NSString *)kUTTypeMovie ];
	picker.delegate = self;
	[self presentViewController:picker animated:YES completion:nil];
}

- (void)handleAttachPickOfMovie:(NSString *)moviePath image:(UIImage *)image assetURL:(NSURL *)assetURL {
	NSString *mode = self.attachMode;
	self.attachMode = nil;
	if (self.postingBlocked)
		return;
	if ([self blockSendForSlowMode])
		return;

	if ([mode isEqualToString:@"animation"]) {
		if (!moviePath.length) {
			[self showAlertTitle:@"" message:TGStr_Chat_AGIFIsMadeFromA()];
			return;
		}
		AVURLAsset *animationSource = [TGAVClass(AVURLAsset)
			URLAssetWithURL:[NSURL fileURLWithPath:moviePath]
					options:nil];
		AVAssetTrack *animationTrack = [[animationSource tracksWithMediaType:TGAVString(AVMediaTypeVideo)]
			firstObject];
		CGSize animationSize = CGSizeApplyAffineTransform(animationTrack.naturalSize,
			animationTrack.preferredTransform);
		[TGMessageService sendAnimationAtPath:moviePath
									   toChat:self.chatId
									   thread:self.threadId
					  directMessagesTopic:self.directMessagesTopicId
								  replyTo:self.replyToId
								  caption:@""
								 duration:(NSInteger)CMTimeGetSeconds(animationSource.duration)
									width:(NSInteger)fabs(animationSize.width)
								   height:(NSInteger)fabs(animationSize.height)
								  options:[self sendOptionsDictionary]
							   completion:[self mediaSendFailureCompletionWithText:TGStr_Toast_CouldNotSendMessage()]];
		[self clearComposeState];
		dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kDeferredActionDelay * NSEC_PER_SEC)),
			dispatch_get_main_queue(), ^{ [self reload]; });
		return;
	}

	if ([mode isEqualToString:@"document"]) {
		if (moviePath.length) {
			[self finishSendingDocumentAtPath:moviePath];
			return;
		}
		if (assetURL) {
			[self sendOriginalAssetAsDocumentAtURL:assetURL fallbackImage:image];
			return;
		}
		[self stageImageForSending:image completion:^(NSString *path) {
			[self finishSendingDocumentAtPath:path];
		}];
		return;
	}
}

@end
