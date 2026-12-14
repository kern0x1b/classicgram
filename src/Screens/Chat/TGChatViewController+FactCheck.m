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

@implementation TGChatViewController (FactCheck)

- (void)showFactCheckPromptForMessage:(int64_t)messageId existing:(NSString *)existing {
	self.factCheckMessageId = messageId;
	BOOL hasExisting = [existing isKindOfClass:NSString.class] && existing.length > 0;
	UIAlertView *ask = hasExisting
		? [[TGAlertView alloc] initWithTitle:TGStr_Message_FactCheck()
									 message:TGStr_FactCheck_Placeholder()
									delegate:self
						   cancelButtonTitle:TGStr_Common_Cancel()
						   otherButtonTitles:TGStr_Appearance_RemoveTheme(), TGStr_Conversation_LinkDialogSave(), nil]
		: [[TGAlertView alloc] initWithTitle:TGStr_Message_FactCheck()
									 message:TGStr_FactCheck_Placeholder()
									delegate:self
						   cancelButtonTitle:TGStr_Common_Cancel()
						   otherButtonTitles:TGStr_Conversation_LinkDialogSave(), nil];
	if ([ask respondsToSelector:@selector(setAlertViewStyle:)])
		ask.alertViewStyle = UIAlertViewStylePlainTextInput;
	if (hasExisting && [ask respondsToSelector:@selector(textFieldAtIndex:)])
		[ask textFieldAtIndex:0].text = existing;
	ask.tag = kFactCheckAlertTag;
	[ask show];
}

- (void)handleFactCheckAlert:(UIAlertView *)alertView buttonIndex:(NSInteger)buttonIndex {
	if (buttonIndex == alertView.cancelButtonIndex)
		return;
	int64_t messageId = self.factCheckMessageId;
	if (!messageId)
		return;

	BOOL isRemove = alertView.numberOfButtons == 3 && buttonIndex == 1;
	NSString *text = isRemove ? @"" : [alertView textFieldAtIndex:0].text;
	if (!isRemove && !text.length)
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
