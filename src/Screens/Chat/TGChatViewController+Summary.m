#import "TGChatViewController.h"
#import "TGFriendlyError.h"
#import "TDLib.h"
#import "TGNetworkDerivation.h"
#import "TGMessageModel.h"
#import "TGMessageMedia.h"
#import "TGFlattenTranslationAnswer.h"
#import "TGChatViewControllerInternal.h"
#import "TGTranslationResponseStaleness.h"
#import "TGTranslationLanguageCode.h"
#import "TGClient.h"
#import "TGGroupService.h"
#import "TGGroupsDerivation.h"
#import "TGMessageService.h"
#import "TGSettingsService.h"
#import "TGClient+ChatState.h"
#import "TGClient+Messages.h"
#import "TGClient+Network.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGRichText.h"
#import "TGTheme.h"
#import "TGSnackbar.h"
#import "TGActionSheet.h"
#import "TGPopupMenu.h"
#import "TGForwardPicker.h"
#import "TGClient+MessageContent.h"
#import "TGReactionPickerView.h"
#import "TGMessageActionsSheet.h"
#import "TGTextSelectionOverlay.h"
#import "TGStickerCatalogService.h"
#import "TGClient+Notifications.h"
#import "TGClient+SecretChats.h"
#import "TGClient+Groups.h"
#import "TGClient+Premium.h"
#import "TGQuotePickerViewController.h"
#import "TGAlertView.h"
#import "TGActionSheetIndexBuilder.h"
#import <MobileCoreServices/MobileCoreServices.h>
#import <MediaPlayer/MediaPlayer.h>
#import "TGLazyFramework.h"
#import "TGClient+Translation.h"
#import "TGClient+AiWriting.h"
#import "TGAssetPicker.h"
#import "TGSeenByViewController.h"
#import "TGClient+ChatList.h"
#import "TGClient+TDSenders.h"
#import "TGForwardChunking.h"
#import "TGContactsService.h"
#import "TGProfileService.h"
#import "TGChatService.h"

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
