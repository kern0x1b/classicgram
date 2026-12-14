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

@implementation TGChatViewController (OpenIn)

- (BOOL)offerOpenInForFileAtPath:(NSString *)path fromRow:(NSInteger)row {
	if (!path.length || !self.view.window)
		return NO;
	UIDocumentInteractionController *interaction = [UIDocumentInteractionController
		interactionControllerWithURL:[NSURL fileURLWithPath:path]];
	if (!interaction)
		return NO;
	interaction.delegate = self;

	CGRect rect = self.view.bounds;
	if (row >= 0 && row < [self displayRowCount])
		rect = [self.table convertRect:[self.table rectForRowAtIndexPath:
											   [NSIndexPath indexPathForRow:row inSection:0]]
								toView:self.view];

	self.documentInteraction = interaction;
	if ([interaction presentOpenInMenuFromRect:rect inView:self.view animated:YES])
		return YES;
	self.documentInteraction = nil;
	return NO;
}

- (void)documentInteractionControllerDidDismissOpenInMenu:
	(UIDocumentInteractionController *)controller {
	if (self.documentInteraction == controller)
		self.documentInteraction = nil;
}

@end
