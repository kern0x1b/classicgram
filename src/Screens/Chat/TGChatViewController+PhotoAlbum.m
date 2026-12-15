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

@implementation TGChatViewController (PhotoAlbum)
- (void)pickPhotoAlbum {
	if (self.postingBlocked)
		return;
	if (![TGAssetPicker available]) {
		[self showAlertTitle:TGStr_AccessDenied_Title() message:TGStr_AccessDenied_PhotosAndVideos()];
		return;
	}

	TGAssetPicker *picker = [[TGAssetPicker alloc] init];
	picker.selectionLimit = kAlbumSelectionLimit;
	__weak typeof(self) weakSelf = self;
	picker.onCancelled = ^{
		TGChatViewController *strongSelf = weakSelf;
		[strongSelf dismissViewControllerAnimated:YES completion:nil];
	};
	picker.onPicked = ^(NSArray *paths, BOOL spoiler) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf dismissViewControllerAnimated:YES completion:nil];
		[strongSelf sendPickedPhotos:paths spoiler:spoiler];
	};
	[self presentViewController:picker animated:YES completion:nil];
}

- (void)sendPickedPhotos:(NSArray *)paths spoiler:(BOOL)spoiler {
	if (self.postingBlocked)
		return;
	if ([self blockSendForSlowMode])
		return;
	if (!paths.count) {
		return;
	}
	if (self.composeMode == TGComposeModeEdit) {
		[self showAlertTitle:TGStr_Alert_Title_Toast_CantAttachWhileEditing() message:TGStr_Toast_CantAttachWhileEditing()];
		return;
	}

	NSString *caption = @"";
	NSString *typed = [self.input.text stringByTrimmingCharactersInSet:
			[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (typed.length) {
		caption = typed;
		self.input.text = @"";
	}
	NSDictionary *sendOptions = [self sendOptionsDictionary];
	int64_t replyToId = self.replyToId;
	[self clearComposeState];

	if (paths.count == 1) {
		[TGMessageService sendChatAction:@"uploadingPhoto" toChat:self.chatId thread:self.threadId];
		[TGMessageService sendPhotoAtPath:[paths objectAtIndex:0]
								   toChat:self.chatId
								   thread:self.threadId
					  directMessagesTopic:self.directMessagesTopicId
								  replyTo:replyToId
								  caption:caption
								  spoiler:spoiler
					  selfDestructSeconds:[self mediaSelfDestruct]
								  options:sendOptions
							   completion:[self mediaSendFailureCompletionWithText:TGStr_Toast_CouldNotSendPhotos() afterSend:^{
								   [TGMessageService sendChatAction:@"cancel" toChat:self.chatId thread:self.threadId];
								   [self reload];
							   }]];
		[self clearMediaSelfDestruct];
		return;
	}

	NSInteger albumSelfDestruct = [self mediaSelfDestruct];
	[self clearMediaSelfDestruct];
	[self sendAlbumBatch:paths caption:caption spoiler:spoiler
		selfDestructSeconds:albumSelfDestruct replyTo:replyToId options:sendOptions];
}

- (void)sendAlbumBatch:(NSArray *)paths caption:(NSString *)caption spoiler:(BOOL)spoiler selfDestructSeconds:(NSInteger)selfDestructSeconds replyTo:(int64_t)replyToId options:(NSDictionary *)options {
	if (!paths.count)
		return;

	NSInteger take = MIN((NSUInteger)kAlbumBatchLimit, paths.count);
	NSArray *batch = [paths subarrayWithRange:NSMakeRange(0, take)];
	NSArray *rest = [paths subarrayWithRange:NSMakeRange(take, paths.count - take)];

	__weak typeof(self) weakSelf = self;
	[TGMessageService sendChatAction:@"uploadingPhoto" toChat:self.chatId thread:self.threadId];
	[TGMessageService sendPhotoAlbumAtPaths:batch
									 toChat:self.chatId
									 thread:self.threadId
						directMessagesTopic:self.directMessagesTopicId
									replyTo:replyToId
									caption:caption
									spoiler:spoiler
						selfDestructSeconds:selfDestructSeconds
									options:options
								 completion:^(__unused TDMessages *messages, TDError *error) {
									 TGChatViewController *strongSelf = weakSelf;
									 if (!strongSelf)
										 return;
									 if (error) {
										 [TGMessageService sendChatAction:@"cancel" toChat:strongSelf.chatId thread:strongSelf.threadId];
										 [strongSelf showAlertTitle:TGStr_Alert_Title_Toast_CouldNotSendPhotos() message:nil];
										 [strongSelf reload];
										 return;
									 }
									 if (rest.count) {
										 [strongSelf sendAlbumBatch:rest caption:@"" spoiler:spoiler
												selfDestructSeconds:selfDestructSeconds
															replyTo:0
															options:options];
										 return;
									 }
									 [TGMessageService sendChatAction:@"cancel" toChat:strongSelf.chatId thread:strongSelf.threadId];
									 [strongSelf reload];
								 }];
}
@end
