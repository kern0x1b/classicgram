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

static NSString *TGStageOriginalAssetAsDocument(ALAsset *asset) {
	ALAssetRepresentation *representation = [asset defaultRepresentation];
	if (!representation)
		return nil;

	long long size = [representation size];
	if (size <= 0)
		return nil;

	NSMutableData *data = [NSMutableData dataWithLength:(NSUInteger)size];
	NSError *error = nil;
	NSUInteger read = [representation getBytes:data.mutableBytes
									 fromOffset:0
										 length:(NSUInteger)size
										  error:&error];
	if (error || read != (NSUInteger)size)
		return nil;

	NSString *extension = [representation.filename pathExtension];
	if (!extension.length)
		extension = @"dat";
	NSString *name = [NSString stringWithFormat:@"outgoing-%.0f.%@",
		[[NSDate date] timeIntervalSince1970] * 1000, extension];
	NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:name];
	if (![data writeToFile:path atomically:YES])
		return nil;
	return path;
}



@implementation TGChatViewController (Document)

- (void)finishSendingDocumentAtPath:(NSString *)path {
	if ([self blockSendForSlowMode])
		return;
	[TGMessageService sendChatAction:@"uploadingDocument" toChat:self.chatId thread:self.threadId];
	[TGMessageService sendDocumentAtPath:path
								  toChat:self.chatId
								  thread:self.threadId
					 directMessagesTopic:self.directMessagesTopicId
								 replyTo:self.replyToId
								 caption:@""
								 options:[self sendOptionsDictionary]
							  completion:[self mediaSendFailureCompletionWithText:TGStr_Toast_CouldNotSendMessage()]];
	[self clearComposeState];
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kDeferredActionDelay * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{
			[TGMessageService sendChatAction:@"cancel" toChat:self.chatId thread:self.threadId];
			[self reload];
		});
}

- (void)sendOriginalAssetAsDocumentAtURL:(NSURL *)assetURL fallbackImage:(UIImage *)fallbackImage {
	ALAssetsLibrary *library = [[TGALClass(ALAssetsLibrary) alloc] init];
	__weak typeof(self) weakSelf = self;
	void (^sendFallback)(void) = ^{
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf stageImageForSending:fallbackImage completion:^(NSString *path) {
			[strongSelf finishSendingDocumentAtPath:path];
		}];
	};
	[library assetForURL:assetURL resultBlock:^(ALAsset *asset) {
		if (!asset) {
			dispatch_async(dispatch_get_main_queue(), sendFallback);
			return;
		}
		dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
			NSString *path = TGStageOriginalAssetAsDocument(asset);
			dispatch_async(dispatch_get_main_queue(), ^{
				TGChatViewController *strongSelf = weakSelf;
				if (!strongSelf)
					return;
				if (!path.length) {
					sendFallback();
					return;
				}
				[strongSelf finishSendingDocumentAtPath:path];
			});
		});
	} failureBlock:^(NSError *error) {
		dispatch_async(dispatch_get_main_queue(), sendFallback);
	}];
}

@end
