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

@implementation TGChatViewController (AnimatedEmoji)

- (void)presentAnimatedEmojiLottieEffectAtPath:(NSString *)path {
	TGLottieView *effect = [[TGLottieView alloc] initWithFrame:CGRectMake(0, 0, 220, 220)];
	effect.center = CGPointMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds));
	effect.userInteractionEnabled = NO;
	effect.loopEnabled = NO;
	if (![effect loadTGSFile:path])
		return;
	[self.view addSubview:effect];
	[effect play];
	[UIView animateWithDuration:0.3 delay:2.3 options:0 animations:^{
		effect.alpha = 0.0f;
	} completion:^(BOOL finished) {
		[effect stop];
		[effect removeFromSuperview];
	}];
}

- (void)presentAnimatedEmojiStaticEffectAtPath:(NSString *)path {
	dispatch_async(TGImageDecodeQueue(), ^{
		UIImage *sticker = [UIImage imageWithContentsOfFile:path];
		if (!sticker && [path.pathExtension.lowercaseString isEqualToString:@"webp"])
			sticker = [UIImage convertFromWebP:path compressedData:nil error:nil];
		if (!sticker)
			return;
		UIImage *resized = TGImageDrawnAtPointSize(sticker, CGSizeMake(140, 140));
		dispatch_async(dispatch_get_main_queue(), ^{
			UIImageView *effect = [[UIImageView alloc] initWithImage:resized];
			effect.frame = CGRectMake(0, 0, 140, 140);
			effect.center = CGPointMake(CGRectGetMidX(self.view.bounds),
				CGRectGetMidY(self.view.bounds));
			effect.userInteractionEnabled = NO;
			[self.view addSubview:effect];
			[UIView animateWithDuration:0.9 animations:^{
				effect.alpha = 0.0f;
			} completion:^(BOOL finished) {
				[effect removeFromSuperview];
			}];
		});
	});
}

- (void)playAnimatedEmojiSticker:(long long)stickerFileId animated:(BOOL)isAnimated {
	if (stickerFileId <= 0)
		return;
	__weak typeof(self) weakSelf = self;
	[TGFileDownloadService downloadFile:stickerFileId completion:^(NSString *path) {
		TGChatViewController *innerSelf = weakSelf;
		if (!innerSelf || !path.length)
			return;
		if (isAnimated) {
			dispatch_async(dispatch_get_main_queue(), ^{
				TGChatViewController *host = weakSelf;
				[host presentAnimatedEmojiLottieEffectAtPath:path];
			});
			return;
		}
		[innerSelf presentAnimatedEmojiStaticEffectAtPath:path];
	}];
}

- (void)installAnimatedEmojiHandler {
	if (self.animatedEmojiObserverToken)
		return;
	__weak typeof(self) weakSelf = self;
	self.animatedEmojiObserverToken = [TGAnimatedEmojiClicked
		observeOnMainQueue:^(TGAnimatedEmojiClickedPayload *payload) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (payload.chatId != strongSelf.chatId)
			return;
		[strongSelf playAnimatedEmojiSticker:payload.stickerFileId animated:payload.isAnimated];
	}];
}

- (void)playAnimatedEmojiEffectFor:(int64_t)messageId {
	__weak typeof(self) weakSelf = self;
	[TGMessageService clickAnimatedEmojiMessageWithChatId:self.chatId messageId:messageId completion:^(TDSticker *sticker, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf || error)
			return;
		[strongSelf playAnimatedEmojiSticker:sticker.sticker.identifier
									animated:sticker.format.kind == TDStickerFormatKindStickerFormatTgs];
	}];
}

@end
