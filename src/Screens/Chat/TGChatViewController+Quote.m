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

@implementation TGChatViewController (Quote)
- (void)pickQuoteFromMessage:(TGMessagePresentation *)m {
	if (![m.messageId isKindOfClass:NSNumber.class])
		return;
	if (![self messageHasQuotableText:m])
		return;
	NSString *whole = [self originalTextOf:m];
	if (!whole.length)
		return;

	NSArray *entities = [self originalEntitiesOf:m];
	int64_t messageId = m.message.identifier;
	NSString *author = m.message.isOutgoing
		? TGStr_DialogList_You()
		: [TGContactsService nameForUserId:TGMessageSenderUserId(m)];

	TGQuotePickerViewController *picker =
		[[TGQuotePickerViewController alloc] initWithText:whole entities:entities author:author];
	__weak typeof(self) weakSelf = self;
	picker.onQuote = ^(NSString *fragment, NSArray *quoteEntities, NSInteger position) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf || !fragment.length)
			return;
		[strongSelf setComposeMode:TGComposeModeReply messageId:messageId];
		strongSelf.replyQuoteText = fragment;
		strongSelf.replyQuoteEntities = quoteEntities;
		strongSelf.replyQuotePosition = position;
		[strongSelf.sendButton setTitle:TGStr_MediaPicker_Send() forState:UIControlStateNormal];
		[strongSelf showComposeBanner:TGStr_Chat_ReplyPanel_ReplyTo(strongSelf.replyQuoteText)];
		[strongSelf.input becomeFirstResponder];
	};
	[self.navigationController pushViewController:picker animated:YES];
}
@end
