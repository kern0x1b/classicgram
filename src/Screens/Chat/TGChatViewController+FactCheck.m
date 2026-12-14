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

@implementation TGChatViewController (FactCheck)
- (void)showFactCheckPromptForMessage:(int64_t)messageId existing:(NSString *)existing {
	self.factCheckMessageId = messageId;
	BOOL hasExisting = [existing isKindOfClass:NSString.class] && existing.length > 0;
	if (!hasExisting) {
		[self presentFactCheckFieldWithText:nil];
		return;
	}
	NSArray *actions = @[
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Conversation_ContextMenuEditFactCheck() action:@"edit"],
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Conversation_ContextMenuRemoveFactCheck() action:@"remove" type:TGActionSheetActionTypeDestructive],
		[[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:@"cancel" type:TGActionSheetActionTypeCancel] ];
	__weak typeof(self) weakSelf = self;
	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:nil
														actions:actions
													actionBlock:^(__unused id target, NSString *action) {
														TGChatViewController *strongSelf = weakSelf;
														if ([action isEqualToString:@"edit"])
															[strongSelf presentFactCheckFieldWithText:existing];
														else if ([action isEqualToString:@"remove"])
															[strongSelf applyFactCheckText:@""];
													}
														 target:self];
	[sheet tg_showFromRect:self.messageActionsAnchor inView:self.view];
}

- (void)presentFactCheckFieldWithText:(NSString *)existing {
	__weak typeof(self) weakSelf = self;
	__block __weak TGAlertView *weakAsk = nil;
	TGAlertView *ask = [[TGAlertView alloc] initWithTitle:TGStr_Message_FactCheck()
		message:TGStr_FactCheck_Placeholder()
		cancelButtonTitle:TGStr_Common_Cancel()
		okButtonTitle:TGStr_Conversation_LinkDialogSave()
		completionBlock:^(bool okButtonPressed) {
			if (!okButtonPressed)
				return;
			NSString *text = [weakAsk textFieldAtIndex:0].text;
			if (!text.length)
				return;
			[weakSelf applyFactCheckText:text];
		}];
	weakAsk = ask;
	if ([ask respondsToSelector:@selector(setAlertViewStyle:)])
		ask.alertViewStyle = UIAlertViewStylePlainTextInput;
	if (existing.length && [ask respondsToSelector:@selector(textFieldAtIndex:)])
		[ask textFieldAtIndex:0].text = existing;
	[ask show];
}

- (void)applyFactCheckText:(NSString *)text {
	int64_t messageId = self.factCheckMessageId;
	if (!messageId)
		return;

	int64_t chatId = self.chatId;
	__weak typeof(self) weakSelf = self;
	[TGMessageService setFactCheck:text forMessage:messageId inChat:chatId
						 completion:^(BOOL ok) {
							 TGChatViewController *strongSelf = weakSelf;
							 if (!strongSelf)
								 return;
							 if (!ok) {
								 [strongSelf showAlertTitle:@"" message:TGStr_Toast_CouldNotSaveFactCheck()];
								 return;
							 }
							 [strongSelf reload];
						 }];
}
@end
