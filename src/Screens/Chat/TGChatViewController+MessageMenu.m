#import "TDLib.h"
#import "TGMessagePreview.h"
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
#import "TGDateUtils.h"
#import "TGFlattenTranslationAnswer.h"
#import "TGForwardChunking.h"
#import "TGForwardPicker.h"
#import "TGFriendlyError.h"
#import "TGGroupService.h"
#import "TGGroupsDerivation.h"
#import "TGImageStaging.h"
#import "TGLiveLocationExpiry.h"
#import "TGLiveLocationFix.h"
#import "TGLocalization.h"
#import "TGMediaSendPreviewViewController.h"
#import "TGMessageActionsSheet.h"
#import "TGMessageMedia.h"
#import "TGMessageModel.h"
#import "TGMessageService.h"
#import "TGNetworkDerivation.h"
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

@implementation TGChatViewController (MessageMenu)

- (void)anchorSheetToView:(UIView *)view {
	[self anchorSheetToRect:view.bounds inView:view];
}

- (void)anchorSheetToRect:(CGRect)rect inView:(UIView *)view {
	self.sheetAnchorRect = [view convertRect:rect toView:self.view];
}

- (void)anchorSheetToRow:(NSInteger)row {
	if (row == NSNotFound)
		return;
	[self anchorSheetToRect:[self.table rectForRowAtIndexPath:[NSIndexPath indexPathForRow:row inSection:0]] inView:self.table];
}

- (void)performMessageAction:(NSString *)action {
	TGMessagePresentation *m = self.actionMessage;
	if (![m.messageId isKindOfClass:NSNumber.class])
		return;
	int64_t messageId = m.message.identifier;
	[self anchorSheetToRow:[self rowForMessageId:messageId]];
	NSString *bodyText = [self originalTextOf:m];
	__weak typeof(self) weakSelf = self;

	if ([action isEqualToString:TGMessageActionReact]) {
		[self showReactionPickerForMessage:messageId
								  fromView:[self bubbleViewForMessageId:messageId]];

	} else if ([action isEqualToString:TGMessageActionSeenBy]) {
		if (self.actionsSheet.canGetViewers) {
			TGSeenByViewController *seenBy = [[TGSeenByViewController alloc] initWithMessageId:messageId chatId:self.chatId];
			[self.navigationController pushViewController:seenBy animated:YES];
		} else if (self.actionsSheet.canGetReadDate) {
			[TGMessageService readDateOfMessage:messageId
										   inChat:self.chatId
									   completion:^(NSString *status, NSTimeInterval when) {
										   TGChatViewController *strongSelf = weakSelf;
										   if (!strongSelf)
											   return;
										   NSString *detail = TGStr_Chat_NotReadYet();
										   if ([status isEqualToString:@"read"] && when > 0)
											   detail = [TGDateUtils
												   localizedStringFromDate:[NSDate dateWithTimeIntervalSince1970:when]
																 dateStyle:NSDateFormatterShortStyle
																 timeStyle:NSDateFormatterShortStyle];
										   else if ([status isEqualToString:@"tooOld"])
											   detail = TGStr_Chat_TooOldToTell();
										   else if ([status isEqualToString:@"theirPrivacy"] ||
											   [status isEqualToString:@"myPrivacy"])
											   detail = TGStr_Chat_HiddenByPrivacy();
										   [strongSelf showAlertTitle:TGStr_DialogList_Read() message:detail];
									   }];
		}

	} else if ([action isEqualToString:TGMessageActionViewAuthor]) {
		[TGMessageService actualAuthorOfMessage:messageId
							   inChat:self.chatId
						   completion:^(NSString *name, int64_t userId) {
							   TGChatViewController *strongSelf = weakSelf;
							   if (!strongSelf)
								   return;
							   (void)userId;
							   [strongSelf showAlertTitle:TGStr_Chat_ViewAuthor() message:name];
						   }];

	} else if ([action isEqualToString:TGMessageActionReply]) {
		[self setComposeMode:TGComposeModeReply messageId:messageId];
		[self.sendButton setTitle:TGStr_MediaPicker_Send() forState:UIControlStateNormal];
		[self showComposeBanner:TGStr_Conversation_ReplyMessagePanelTitle(bodyText.length ? bodyText : (TGMessageKindLabel(m.kind) ?: TGStr_Message_Generic()))];
		[self.input becomeFirstResponder];

	} else if ([action isEqualToString:TGMessageActionEdit] ||
		[action isEqualToString:TGMessageActionSuggestPostEditMessage]) {
		[self setComposeMode:TGComposeModeEdit messageId:messageId];
		self.editingIsCaption = TGMessageKindTakesCaption(m.kind);
		self.editingCaptionAboveMedia = m.captionAboveMedia;
		self.editingLinkPreviewOptions = m.linkPreviewOptions;
		self.preEditDraftText = self.input.text;
		[self seedPendingStyleEntitiesFromMessage:m];
		self.input.text = bodyText;
		[self inputChanged];
		[self.sendButton setTitle:TGStr_Conversation_LinkDialogSave() forState:UIControlStateNormal];
		[self showComposeBanner:TGStr_Chat_SendMessageMenu_EditMessage()];
		[self.input becomeFirstResponder];

	} else if ([action isEqualToString:TGMessageActionCopy]) {
		if (bodyText.length)
			[UIPasteboard generalPasteboard].string = bodyText;

	} else if ([action isEqualToString:TGMessageActionSelectText]) {
		[self beginTextSelectionForMessage:m];

	} else if ([action isEqualToString:TGMessageActionCopyLink]) {
		[TGMessageService linkForMessage:messageId inChat:self.chatId inThread:(self.threadId != 0)
							   completion:^(NSString *link, BOOL isPublic) {
								   TGChatViewController *strongSelf = weakSelf;
								   if (!strongSelf)
									   return;
								   if (!link.length) {
									   [strongSelf showAlertTitle:TGStr_Alert_Title_CouldNotGetLink() message:nil];
									   return;
								   }
								   [UIPasteboard generalPasteboard].string = link;
								   [strongSelf showAlertTitle:TGStr_Story_ToastLinkCopied() message:link];
							   }];

	} else if ([action isEqualToString:TGMessageActionForward]) {
		self.forwardMessageId = messageId;
		self.forwardIds = @[ @(messageId) ];
		[self showForwardOptions];

	} else if ([action isEqualToString:TGMessageActionSaveImage] ||
		[action isEqualToString:TGMessageActionSaveVideo]) {
		[self saveMediaMessageToCameraRoll:m];

	} else if ([action isEqualToString:TGMessageActionSaveGif]) {
		NSNumber *fileId = [TGMessageMedia mediaOf:m.message].fileId;
		if (fileId) {
			[TGStickerCatalogService saveGifWithFileId:[fileId longLongValue] completion:^(TDError *error) {
				TGChatViewController *strongSelf = weakSelf;
				if (!strongSelf)
					return;
				if (error != nil) {
					[strongSelf showAlertTitle:TGStr_Alert_Title_CannotSaveGif() message:TGStr_GifPicker_ThisGIFIsHostedOutsideTelegram()];
					return;
				}
				[TGSnackbar showInView:strongSelf.view text:TGStr_Gallery_GifSaved() seconds:2 onCommit:nil];
			}];
		}

	} else if ([action isEqualToString:TGMessageActionSetNotificationSound]) {
		[TGMessageService notificationSoundPathForMessage:messageId
										  inChat:self.chatId
									  completion:^(NSString *path, NSString *error) {
										  TGChatViewController *strongSelf = weakSelf;
										  if (!strongSelf)
											  return;
										  (void)error;
										  if (!path.length)
											  return;
										  [TGSettingsService addSavedNotificationSoundAtPath:path completion:^(TDNotificationSound *sound, TDError *soundError) {
											  TGChatViewController *innerSelf = weakSelf;
											  if (!innerSelf)
												  return;
											  if (soundError) {
												  [innerSelf showAlertTitle:TGStr_Alert_Title_Toast_CouldNotChangeNotificationSettings() message:nil];
												  return;
											  }
											  [TGSnackbar showInView:innerSelf.view text:TGStr_Notifications_UploadSuccess_Title() seconds:2 onCommit:nil];
										  }];
									  }];

	} else if ([action isEqualToString:TGMessageActionTranslate]) {
		[self translateMessage:messageId];

	} else if ([action isEqualToString:TGMessageActionSummarize]) {
		[self summarizeMessage:messageId];

	} else if ([action isEqualToString:TGMessageActionTranscribe]) {
		[self transcribeMessage:messageId];

	} else if ([action isEqualToString:TGMessageActionQuote]) {
		[self pickQuoteFromMessage:m];

	} else if ([action isEqualToString:TGMessageActionPin]) {
		[self showPinOptionsForMessage:messageId];

	} else if ([action isEqualToString:TGMessageActionUnpin]) {
		[TGMessageService unpinChatMessageWithChatId:self.chatId messageId:messageId completion:^(__unused TDOk *ok, TDError *error) {
								 TGChatViewController *strongSelf = weakSelf;
								 if (!strongSelf)
									 return;
								 if (error) {
									 [strongSelf showAlertTitle:TGStr_Alert_Title_Toast_CouldNotUnpinMessage() message:nil];
									 return;
								 }
								 [strongSelf loadPinnedMessage];
							 }];

	} else if ([action isEqualToString:TGMessageActionSelect]) {
		[self beginSelectionWithMessage:messageId];

	} else if ([action isEqualToString:TGMessageActionReport]) {
		self.reportMessageIds = @[ @(messageId) ];
		[self reportMessages:@[ @(messageId) ] optionId:[NSData data]];

	} else if ([action isEqualToString:TGMessageActionDeleteForMe]) {
		[self deleteMessage:m forEveryone:[TGContactsService isSecretChat:self.chatId]];

	} else if ([action isEqualToString:TGMessageActionDeleteForEveryone]) {
		[self deleteMessage:m forEveryone:YES];

	} else if ([action isEqualToString:TGMessageActionFactCheck]) {
		[self showFactCheckPromptForMessage:messageId
								   existing:m.factCheckText];

	} else if ([action isEqualToString:TGMessageActionApprovePost]) {
		NSString *senderName = [TGContactsService nameForUserId:TGMessageSenderUserId(m)];
		[self confirmApproveSuggestedPost:messageId price:TGMessageSuggestedPostPrice(m) senderName:senderName];

	} else if ([action isEqualToString:TGMessageActionDeclinePost]) {
		[self showDeclineSuggestedPostPrompt:messageId];

	} else if ([action isEqualToString:TGMessageActionSuggestPost]) {
		[self beginSuggestPostForMessageId:messageId currentPrice:TGMessageSuggestedPostPrice(m)];
	}
	self.actionMessage = nil;
}
@end
