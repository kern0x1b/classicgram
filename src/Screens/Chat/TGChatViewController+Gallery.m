#import "TGChatViewController.h"
#import "TGFailedMessageTitle.h"
#import "TDError.h"
#import "TGFriendlyError.h"
#import "TGChatViewControllerInternal.h"
#import "TGLinkPreviewPresentation.h"
#import "TGClient.h"
#import "TGMessageService.h"
#import "UIImage+WebP.h"
#import "TGLazyFramework.h"
#import "TGLottieView.h"
#import "TGMessageService.h"
#import "TGClient+Messages.h"
#import "TGClient+MessageContent.h"
#import "TGClient+Premium.h"
#import "TGPremiumService.h"
#import "TGPremiumDerivation.h"
#import "TGDateUtils.h"
#import "TGContactsService.h"
#import "TGProfileViewController.h"
#import "TGMessageModel.h"
#import "TGMessageMedia.h"
#import "TGClient+Notifications.h"
#import "TGSnackbar.h"
#import "TGStrings.h"
#import "TGFlattenContext.h"
#import "TGFileDownloadService.h"
#import "TGUserDisplayNameStore.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGMessageRowCell.h"
#import "TGChatMessageLayout.h"
#import "TGImageDecode.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGMosaicLayout.h"
#import "TGCallViewController.h"
#import "TGActionSheet.h"
#import "TGMediaFullscreenController.h"
#import "TGMusicPlayer.h"
#import "TGStarsViewController.h"
#import "TGPremiumViewController.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"
#import "TGTheme.h"
#import <MobileCoreServices/MobileCoreServices.h>
#import "TGChatService.h"

@implementation TGChatViewController (Gallery)

- (void)image:(UIImage *)image didFinishSavingWithError:(NSError *)error
				 contextInfo:(void *)contextInfo {
	if (error) {
		[self showAlertTitle:@"" message:TGStr_Toast_CouldNotSaveMedia()];
		return;
	}
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:TGStr_Common_Done()
						 message:TGStr_WebApp_Download_SavedToPhotos()
		delegate:nil
			   cancelButtonTitle:TGStr_Common_OK()
			   otherButtonTitles:nil];
	[alert show];
}

- (NSDictionary *)galleryItemForMessage:(TGMessagePresentation *)m {
	NSString *kind = [m.kind isKindOfClass:NSString.class] ? m.kind : nil;
	BOOL isVideo = [kind isEqualToString:@"messageVideo"];
	if (!isVideo && ![kind isEqualToString:@"messagePhoto"])
		return nil;

	TGMessageMedia *media = [TGMessageMedia mediaOf:m.message];
	NSNumber *pictureId = media.thumbnailFileId;
	NSNumber *movieId = media.fileId;
	NSNumber *fullId = isVideo ? movieId : pictureId;
	if (!fullId || [fullId longLongValue] <= 0)
		return nil;

	NSNumber *thumbId = [self pictureFileIdFor:m] ?: (pictureId ?: fullId);
	NSString *caption = m.text;
	int64_t senderUserId = TGMessageSenderUserId(m);
	int64_t senderChatId = TGMessageSenderChatId(m);
	NSString *author = m.message.isOutgoing
		? nil
		: (senderUserId != 0
				  ? [TGUserDisplayNameStore nameForUserId:senderUserId]
				  : [TGChatService titleForChatId:senderChatId]);

	NSTimeInterval destructAt = m.destructAt;
	NSTimeInterval remainingDestructSeconds = TGRemainingSecondsUntilDestruct(destructAt,
		[NSDate timeIntervalSinceReferenceDate]);

	NSMutableDictionary *item = [NSMutableDictionary dictionaryWithDictionary:@{
		@"fullId" : fullId,
		@"thumbId" : thumbId,
		@"date" : m.date ?: @(0),
		@"messageId" : m.messageId ?: @(0),
		@"duration" : @(media.duration),
		@"isVideo" : @(isVideo),
		@"burns" : @([self messageBurnsOnOpening:m]),
		@"destructTimer" : @(TGMessageDestructTimer(m)),
		@"destructIn" : @(remainingDestructSeconds),
	}];
	if (caption)
		item[@"caption"] = caption;
	if (author)
		item[@"author"] = author;
	NSDictionary *minithumb = m.minithumbnail;
	if (minithumb)
		item[@"minithumb"] = minithumb;
	return item;
}

- (NSArray *)galleryItemsForMessageId:(int64_t)messageId index:(NSInteger *)index {
	NSMutableArray *items = [NSMutableArray array];
	if (index)
		*index = 0;

	for (TGMessagePresentation *m in self.messages) {
		if ([self messageBurnsOnOpening:m] && m.message.identifier != messageId)
			continue;
		NSDictionary *item = [self galleryItemForMessage:m];
		if (!item)
			continue;
		if (index && messageId != 0 && m.message.identifier == messageId)
			*index = (NSInteger)items.count;
		[items addObject:item];
	}
	return items;
}

- (void)showGalleryForMessage:(TGMessagePresentation *)m {
	NSInteger index = 0;
	NSArray *items = [self galleryItemsForMessageId:m.message.identifier index:&index];

	if (items.count == 0) {
		NSDictionary *only = [self galleryItemForMessage:m];
		if (!only)
			return;
		items = @[ only ];
		index = 0;
	}

	TGMediaFullscreenController *viewer = [[TGMediaFullscreenController alloc]
		initWithItems:items
				index:index];
	viewer.chatId = self.chatId;

	__weak typeof(self) weakSelf = self;
	viewer.onMessageDeleted = ^(int64_t deletedId) {
		[weakSelf dropMessageWithId:deletedId];
	};
	viewer.onShowInChat = ^(int64_t shownId) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (![strongSelf scrollToMessageId:shownId])
			[strongSelf loadDeeperHistoryAndScrollTo:shownId];
	};
	viewer.onOpenStickerSet = ^(int64_t setId) {
		[weakSelf openStickerSetWithId:setId];
	};

	[self presentViewController:viewer animated:YES completion:nil];
}

- (void)showGalleryForLinkPreview:(TGLinkPreviewPresentation *)preview {
	NSNumber *fileId = preview.photoFileId;
	if (!fileId || [fileId longLongValue] <= 0)
		return;

	NSMutableDictionary *item = [NSMutableDictionary dictionaryWithDictionary:@{
		@"fullId" : fileId,
		@"thumbId" : fileId,
		@"date" : @(0),
		@"messageId" : @(0),
		@"duration" : @(0),
		@"isVideo" : @NO,
		@"burns" : @NO,
		@"destructTimer" : @0,
		@"destructIn" : @0,
	}];
	if (preview.title)
		item[@"caption"] = preview.title;

	TGMediaFullscreenController *viewer = [[TGMediaFullscreenController alloc]
		initWithItems:@[ item ]
				index:0];
	viewer.chatId = self.chatId;
	[self presentViewController:viewer animated:YES completion:nil];
}

@end
