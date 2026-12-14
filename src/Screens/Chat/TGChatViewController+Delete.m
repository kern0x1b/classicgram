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

@implementation TGChatViewController (Delete)
- (void)deleteMessage:(TGMessagePresentation *)m forEveryone:(BOOL)forEveryone {
	BOOL isPaidSuggestedPost = m.message.isPaidStarSuggestedPost || m.message.isPaidGramSuggestedPost;
	if (!isPaidSuggestedPost) {
		[self performDeleteMessage:m forEveryone:forEveryone];
		return;
	}

	self.pendingDeleteMessage = m;
	self.pendingDeleteForEveryone = forEveryone;
	NSTimeInterval sentAt = m.message.date;
	__weak typeof(self) weakSelf = self;
	[TGSettingsService optionNamed:@"suggested_post_lifetime_min" completion:^(TDOptionValue *value, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		NSNumber *lifetime = error ? nil : TGNetworkOptionNumber(value);
		NSTimeInterval lifetimeMin = lifetime ? [lifetime doubleValue] : -1;
		NSTimeInterval elapsed = [[NSDate date] timeIntervalSince1970] - sentAt;
		if (lifetimeMin >= 0 && sentAt > 0 && elapsed >= lifetimeMin) {
			TGMessagePresentation *readyMessage = strongSelf.pendingDeleteMessage;
			BOOL readyForEveryone = strongSelf.pendingDeleteForEveryone;
			strongSelf.pendingDeleteMessage = nil;
			[strongSelf performDeleteMessage:readyMessage forEveryone:readyForEveryone];
			return;
		}
		TGMessagePresentation *pendingMessage = strongSelf.pendingDeleteMessage;
		BOOL pendingForEveryone = strongSelf.pendingDeleteForEveryone;
		strongSelf.pendingDeleteMessage = nil;
		if (!pendingMessage)
			return;
		__weak typeof(strongSelf) weakOwner = strongSelf;
		NSInteger row = [strongSelf rowForMessageId:pendingMessage.message.identifier];
		CGRect anchorRect = (row != NSNotFound)
			? [strongSelf.table rectForRowAtIndexPath:[NSIndexPath indexPathForRow:row inSection:0]]
			: strongSelf.table.bounds;
		[TGActionSheet confirmDestructiveWithTitle:TGStr_Chat_PostApproval_DeleteWarning_Text()
								  destructiveTitle:TGStr_Common_Delete()
										  fromRect:anchorRect
											inView:strongSelf.table
										completion:^{
											[weakOwner performDeleteMessage:pendingMessage forEveryone:pendingForEveryone];
										}
										 cancelled:nil];
	}];
}

- (void)performDeleteMessage:(TGMessagePresentation *)m forEveryone:(BOOL)forEveryone {
	int64_t messageId = m.message.identifier;
	int64_t chatId = self.chatId;

	NSMutableArray *without = [self.messages mutableCopy];
	[without removeObject:m];
	self.messages = without;
	[self.table reloadData];
	[self updateEmptyState];

	__weak typeof(self) weakSelf = self;
	[TGSnackbar showInView:self.view
					  text:(forEveryone ? TGStr_Chat_DeletedForEveryone() : TGStr_Chat_DeletedForYou())
				   seconds:5
					  kind:TGSnackbarKindDestructiveUndo
				  onCommit:^{
					  [TGMessageService deleteMessagesWithChatId:chatId
													messageIds:@[ @(messageId) ]
														revoke:forEveryone
													completion:^(__unused TDOk *ok, TDError *error) {
												 TGChatViewController *strongSelf = weakSelf;
												 if (!strongSelf)
													 return;
												 if (error) {
													 [strongSelf showAlertTitle:@"" message:TGStr_Toast_CouldNotDeleteMessages()];
													 [strongSelf reload];
												 }
											 }];
				  } onUndo:^{ [weakSelf restoreDeletedMessages:@[ m ]]; }];
	[self offerModerationForMessage:m];
}

- (void)restoreDeletedMessages:(NSArray *)removed {
	self.messages = [self messagesMerging:removed];
	[self.table reloadData];
	[self updateEmptyState];
}
@end
