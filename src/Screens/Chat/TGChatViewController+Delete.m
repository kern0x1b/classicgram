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
		TGAlertView *warn = [TGAlertView alloc];
		warn = [warn initWithTitle:TGStr_Chat_PostApproval_DeleteWarning_Title()
							message:TGStr_Chat_PostApproval_DeleteWarning_Text()
						   delegate:strongSelf
				  cancelButtonTitle:TGStr_Common_Cancel()
				  otherButtonTitles:TGStr_Common_Delete(), nil];
		warn.tag = kSuggestedPostDeleteWarningAlertTag;
		[warn show];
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
				  }];
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(6.0 * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{ [weakSelf reload]; });

	[self offerModerationForMessage:m];
}

@end
