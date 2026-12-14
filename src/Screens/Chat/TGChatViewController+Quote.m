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
