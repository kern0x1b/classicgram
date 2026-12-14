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

@implementation TGChatViewController (Pin)
- (void)showPinOptionsForMessage:(int64_t)messageId {
	self.pinMessageId = messageId;
	__weak typeof(self) weakSelf = self;
	NSMutableArray *titles = [NSMutableArray arrayWithObjects:TGStr_Conversation_PinMessageAlert_PinAndNotifyMembers(), TGStr_Conversation_PinMessageAlert_OnlyPin(), nil];
	if (!self.group)
		[titles addObject:TGStr_Conversation_PinMessagesForMe()];
	NSMutableArray *actions = [NSMutableArray array];
	for (NSString *title in titles)
		[actions addObject:[TGActionSheetAction actionWithTitle:title handler:^{
			[weakSelf runPinOption:title];
		}]];
	TGActionSheetAction *cancelAction = [[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:nil type:TGActionSheetActionTypeCancel];
	cancelAction.handler = ^{
		weakSelf.pinMessageId = 0;
	};
	[actions addObject:cancelAction];
	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:TGStr_Conversation_PinOlderMessageAlertTitle() actions:actions actionBlock:nil target:nil];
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
