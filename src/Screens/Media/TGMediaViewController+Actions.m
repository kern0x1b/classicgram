#import "TGMediaViewControllerInternal.h"
#import "TGFileDownloadService.h"
#import "TGMusicPlayer.h"
#import "TGWebViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGLazyFramework.h"
#import "TGFileDetailsViewController.h"

#import <MediaPlayer/MediaPlayer.h>
#import "TGAlertView.h"

@implementation TGMediaViewController (Actions)

- (void)openItem:(NSDictionary *)item {
	if (self.scope == TGMediaScopeLinks) {
		NSString *url = item[@"url"];
		if (![url isKindOfClass:NSString.class] || url.length == 0)
			return;
		NSURL *target = [NSURL URLWithString:url];
		if (!target.scheme.length) {
			url = [@"http://" stringByAppendingString:url];
			target = [NSURL URLWithString:url];
		}
		if (target)
			[TGWebViewController openURLString:url fromViewController:self];
		return;
	}

	long long fileId = [item[@"fileId"] longLongValue];
	if (fileId <= 0)
		return;

	if (self.scope == TGMediaScopeVoice && ![item[@"isVideoNote"] boolValue]) {
		BOOL outgoing = [item[@"outgoing"] boolValue];
		NSString *sender = outgoing ? @"" : ([item[@"senderName"] isKindOfClass:NSString.class] ? item[@"senderName"] : @"");
		[[TGMusicPlayer shared] playVoiceMessageId:((TDMessage *)item[@"message"]).identifier
											chatId:[item[@"chatId"] longLongValue]
											fileId:fileId
										  duration:[item[@"duration"] integerValue]
											sender:sender
											  date:((TDMessage *)item[@"message"]).date];
		return;
	}

	if ([self.pendingDownloadFileIds containsObject:@(fileId)])
		return;
	[self.pendingDownloadFileIds addObject:@(fileId)];

	[self.spinner startAnimating];
	[TGFileDownloadService startDownloadingFile:fileId priority:32 completion:nil];

	BOOL isMusic = (self.scope == TGMediaScopeMusic) ||
		(self.scope == TGMediaScopeVoice && [item[@"isVideoNote"] boolValue]);
	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService downloadFile:fileId completion:^(NSString *path) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf.pendingDownloadFileIds removeObject:@(fileId)];
		if (!strongSelf.isViewLoaded)
			return;
		if (strongSelf.pendingDownloadFileIds.count == 0)
			[strongSelf.spinner stopAnimating];
		if (path.length == 0) {
			[strongSelf showAlertMessage:TGStr_Media_CouldNotStartDownload()];
			return;
		}
		if (isMusic) {
			MPMoviePlayerViewController *player = [[TGMPClass(MPMoviePlayerViewController) alloc]
				initWithContentURL:[NSURL fileURLWithPath:path]];
			[strongSelf presentMoviePlayerViewControllerAnimated:player];
			return;
		}
		[strongSelf previewFileAtPath:path];
	}];
}

- (void)loadExtensionForMime:(NSString *)mime {
	if (mime.length == 0 || self.extensionCache[mime])
		return;
	self.extensionCache[mime] = @"";

	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService fileExtensionForMimeType:mime completion:^(TDText *text, TDError *error) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf || !strongSelf.isViewLoaded)
			return;
		if (error || text.text.length == 0)
			return;
		strongSelf.extensionCache[mime] = text.text;
		if (strongSelf.scope == TGMediaScopeFiles)
			[strongSelf refreshScreen];
	}];
}

- (void)showDetailsForItem:(NSDictionary *)item {
	long long fileId = [item[@"fileId"] longLongValue];
	if (fileId <= 0)
		return;

	TGFileDetailsViewController *details = [[TGFileDetailsViewController alloc] init];
	details.fileId = fileId;
	details.fileName = item[@"title"];
	details.mimeType = item[@"mime"];
	details.fileType = item[@"fileType"];
	details.chatId = self.chatId;
	details.messageId = ((TDMessage *)item[@"message"]).identifier;
	if (self.navigationController)
		[self.navigationController pushViewController:details animated:YES];
}

- (void)showAlertMessage:(NSString *)message {
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:@""
						 message:message
						delegate:nil
			   cancelButtonTitle:TGStr_Common_OK()
			   otherButtonTitles:nil];
	[alert show];
}

- (void)previewFileAtPath:(NSString *)path {
	self.documentController = [UIDocumentInteractionController
		interactionControllerWithURL:[NSURL fileURLWithPath:path]];
	self.documentController.delegate = self;
	if ([self.documentController presentPreviewAnimated:YES])
		return;
	[self.documentController presentOpenInMenuFromRect:self.view.bounds
												inView:self.view
											  animated:YES];
}

- (UIViewController *)documentInteractionControllerViewControllerForPreview:
	(UIDocumentInteractionController *)controller {
	return self;
}

@end
