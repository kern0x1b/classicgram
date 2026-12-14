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

@implementation TGChatViewController (Pin)

- (void)showPinOptionsForMessage:(int64_t)messageId {
	self.pinMessageId = messageId;
	TGActionSheet *sheetAlloc = [TGActionSheet alloc];
	UIActionSheet *sheet = [sheetAlloc initWithTitle:TGStr_Conversation_PinOlderMessageAlertTitle()
											delegate:self
								   cancelButtonTitle:nil
							  destructiveButtonTitle:nil
								   otherButtonTitles:TGStr_Conversation_PinMessageAlert_PinAndNotifyMembers(),
		TGStr_Conversation_PinMessageAlert_OnlyPin(), nil];
	if (!self.group)
		[sheet addButtonWithTitle:TGStr_Conversation_PinMessagesForMe()];
	sheet.cancelButtonIndex = [sheet addButtonWithTitle:TGStr_Common_Cancel()];
	sheet.tag = kPinOptionsSheetTag;
	UIView *anchor = [self bubbleViewForMessageId:messageId];
	[sheet tg_showFromRect:anchor.bounds inView:anchor];
}

- (void)runPinOption:(NSString *)chosen {
	int64_t messageId = self.pinMessageId;
	self.pinMessageId = 0;
	if (!messageId || !chosen.length)
		return;
	BOOL silently = [chosen isEqualToString:TGStr_Conversation_PinMessageAlert_OnlyPin()] ||
		[chosen isEqualToString:TGStr_Conversation_PinMessagesForMe()];
	BOOL onlyForMe = [chosen isEqualToString:TGStr_Conversation_PinMessagesForMe()];

	__weak typeof(self) weakSelf = self;
	[TGMessageService pinChatMessageWithChatId:self.chatId messageId:messageId disableNotification:silently onlyForSelf:onlyForMe completion:^(__unused TDOk *ok, TDError *error) {
							TGChatViewController *strongSelf = weakSelf;
							if (!strongSelf)
								return;
							if (error) {
								[strongSelf showAlertTitle:@"" message:TGStr_Toast_CouldNotPinMessage()];
								return;
							}
							[strongSelf loadPinnedMessage];
						}];
}

@end
