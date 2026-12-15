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
#import "TGImagePresenter.h"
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
#import <AVFoundation/AVFoundation.h>

@implementation TGChatViewController (MediaLibrary)
- (void)pickMusic {
	if (self.postingBlocked)
		return;
	MPMediaPickerController *picker = [[MPMediaPickerController alloc]
		initWithMediaTypes:MPMediaTypeMusic];
	picker.delegate = self;
	picker.allowsPickingMultipleItems = NO;
	[self presentViewController:picker animated:YES completion:nil];
}

- (void)mediaPicker:(MPMediaPickerController *)mediaPicker
	didPickMediaItems:(MPMediaItemCollection *)collection {
	[mediaPicker dismissViewControllerAnimated:YES completion:nil];

	MPMediaItem *item = [collection.items firstObject];
	NSURL *asset = [item valueForProperty:MPMediaItemPropertyAssetURL];
	if (!asset) {
		[self showAlertTitle:TGStr_Alert_Title_CannotSendTrack() message:nil];
		return;
	}

	NSString *title = [item valueForProperty:MPMediaItemPropertyTitle];
	NSString *performer = [item valueForProperty:MPMediaItemPropertyArtist];
	NSNumber *seconds = [item valueForProperty:MPMediaItemPropertyPlaybackDuration];

	AVURLAsset *source = [AVURLAsset URLAssetWithURL:asset options:nil];
	AVAssetExportSession *export = [[AVAssetExportSession alloc]
		initWithAsset:source
		   presetName:AVAssetExportPresetAppleM4A];
	if (!export) {
		[self showAlertTitle:TGStr_Alert_Title_CannotSendTrack() message:nil];
		return;
	}

	NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:
			[NSString stringWithFormat:@"music-%.0f.m4a",
				[[NSDate date] timeIntervalSince1970] * 1000]];
	export.outputURL = [NSURL fileURLWithPath:path];
	export.outputFileType = AVFileTypeAppleM4A;

	__weak typeof(self) weakSelf = self;
	[export exportAsynchronouslyWithCompletionHandler:^{
		AVAssetExportSessionStatus status = export.status;
		dispatch_async(dispatch_get_main_queue(), ^{
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (status != AVAssetExportSessionStatusCompleted) {
				[strongSelf showAlertTitle:TGStr_Alert_Title_CannotSendTrack() message:nil];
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
							   completion:[strongSelf mediaSendFailureCompletionWithText:TGStr_Toast_CouldNotSendMessage() afterSend:^{
								   [strongSelf reload];
							   }]];
			[strongSelf clearComposeState];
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

	__weak typeof(self) weakSelf = self;
	[TGImagePresenter presentPickerFrom:self sourceType:UIImagePickerControllerSourceTypePhotoLibrary
							 mediaTypes:@[ (NSString *)kUTTypeImage, (NSString *)kUTTypeMovie ] allowsEditing:NO
							 anchorRect:[self attachAnchorRect] inView:self.inputBar
							 completion:^(NSDictionary *info) {
		[weakSelf handlePickedMediaInfo:info];
	}];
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
			[self showAlertTitle:TGStr_Alert_Title_GifFromVideo() message:nil];
			return;
		}
		AVURLAsset *animationSource = [AVURLAsset
			URLAssetWithURL:[NSURL fileURLWithPath:moviePath]
					options:nil];
		AVAssetTrack *animationTrack = [[animationSource tracksWithMediaType:AVMediaTypeVideo]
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
							   completion:[self mediaSendFailureCompletionWithText:TGStr_Toast_CouldNotSendMessage() afterSend:^{
								   [self reload];
							   }]];
		[self clearComposeState];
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
