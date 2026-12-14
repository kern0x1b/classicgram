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

@implementation TGChatViewController (Summary)
- (void)summarizeMessage:(int64_t)messageId {
	if (self.aiSummaries[@(messageId)]) {
		[self.aiSummaries removeObjectForKey:@(messageId)];
		[self tg_invalidateLayoutForMessageId:messageId];
		[self.table reloadData];
		return;
	}

	__weak typeof(self) weakSelf = self;
	[TGMessageService summarizeMessage:messageId
						 inChat:self.chatId
		translateToLanguageCode:@""
						   tone:@""
					 completion:^(NSString *text, NSString *errorMessage) {
						 TGChatViewController *strongSelf = weakSelf;
						 if (!strongSelf)
							 return;
						 if (!text.length) {
							 if ([strongSelf aiPremiumRequiredFor:errorMessage])
								 [strongSelf showAlertTitle:TGStr_TextProcessing_LimitToast_Title()
											message:TGStr_TextProcessing_LimitToast_Text()];
							 else
								 [strongSelf showAlertTitle:@"" message:TGStr_Toast_CouldNotSummarizeMessage()];
							 return;
						 }
						 strongSelf.aiSummaries[@(messageId)] = text;
						 [strongSelf tg_invalidateLayoutForMessageId:messageId];
						 [strongSelf.table reloadData];
					 }];
}

- (BOOL)aiPremiumRequiredFor:(NSString *)errorMessage {
	return [errorMessage rangeOfString:@"PREMIUM" options:NSCaseInsensitiveSearch].location != NSNotFound;
}
@end
