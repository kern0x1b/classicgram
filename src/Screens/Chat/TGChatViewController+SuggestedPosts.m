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

@implementation TGChatViewController (SuggestedPosts)

- (void)confirmApproveSuggestedPost:(int64_t)messageId price:(NSString *)price senderName:(NSString *)senderName {
	NSString *message = price.length
		? TGStr_Chat_PostApproval_WillPay(price)
		: TGStr_Chat_PostSuggestion_Approve_AdminConfirmationText(senderName.length ? senderName : TGStr_Notification_ForwardFromUnknownUser());
	TGAlertView *confirmAlloc = [TGAlertView alloc];
	UIAlertView *confirm = [confirmAlloc initWithTitle:TGStr_Chat_PostApproval_Message_ActionApprove()
											   message:message
											  delegate:self
									 cancelButtonTitle:TGStr_Common_Cancel()
									 otherButtonTitles:TGStr_Chat_PostApproval_Message_ActionApprove(), nil];
	confirm.tag = kApprovePostAlertTag;
	self.suggestedPostMessageId = messageId;
	[confirm show];
}

- (void)performApproveSuggestedPost {
	int64_t messageId = self.suggestedPostMessageId;
	if (!messageId)
		return;
	int64_t chatId = self.chatId;
	__weak typeof(self) weakSelf = self;
	[TGMessageService approveSuggestedPostWithChatId:chatId messageId:messageId sendDate:0 completion:^(__unused TDOk *ok, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[strongSelf showAlertTitle:@"" message:TGStr_Toast_CouldNotApproveSuggestedPost()];
			return;
		}
		[strongSelf reload];
	}];
}

- (void)showDeclineSuggestedPostPrompt:(int64_t)messageId {
	self.suggestedPostMessageId = messageId;
	UIAlertView *askAlloc = [TGAlertView alloc];
	UIAlertView *ask = [askAlloc initWithTitle:TGStr_Chat_PostApproval_Message_ActionReject()
									   message:nil
									  delegate:self
							 cancelButtonTitle:TGStr_Common_Cancel()
							 otherButtonTitles:TGStr_Call_Decline(), nil];
	if ([ask respondsToSelector:@selector(setAlertViewStyle:)]) {
		ask.alertViewStyle = UIAlertViewStylePlainTextInput;
		[ask textFieldAtIndex:0].placeholder = TGStr_Chat_PostSuggestion_Reject_Placeholder();
	}
	ask.tag = kDeclinePostAlertTag;
	[ask show];
}

- (void)beginSuggestPostForMessageId:(int64_t)messageId currentPrice:(NSString *)priceText {
	self.suggestedPostMessageId = messageId;
	BOOL editing = priceText.length > 0;
	UIAlertView *alert = [[TGAlertView alloc]
			initWithTitle:(editing ? TGStr_Chat_ContextMenu_SuggestedPost_EditPrice()
								   : TGStr_Chat_ContextMenu_SuggestedPost_Create())
				  message:TGStr_Chat_PostSuggestion_Suggest_OfferDescriptionStars(self.chatTitle.length ? self.chatTitle : TGStr_ChatList_UnnamedChat())
				 delegate:self
		cancelButtonTitle:TGStr_Common_Cancel()
		otherButtonTitles:TGStr_Common_Next(), nil];
	if ([alert respondsToSelector:@selector(setAlertViewStyle:)]) {
		alert.alertViewStyle = UIAlertViewStylePlainTextInput;
		[alert textFieldAtIndex:0].keyboardType = UIKeyboardTypeNumberPad;
		[alert textFieldAtIndex:0].text = @"0";
	}
	alert.tag = kSuggestPostPriceAlertTag;
	[alert show];
}

- (void)showSuggestPostTimingSheet {
	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:nil delegate:self
											  cancelButtonTitle:nil
										 destructiveButtonTitle:nil
											  otherButtonTitles:TGStr_SuggestPost_SetTimeFormat_Any(),
		TGStr_SuggestPost_SetTime_Label(), nil];
	sheet.cancelButtonIndex = [sheet addButtonWithTitle:TGStr_Common_Cancel()];
	sheet.tag = kSuggestPostTimingSheetTag;
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1) inView:self.view];
}

- (void)runSuggestPostTimingOption:(NSString *)title {
	if ([title isEqualToString:TGStr_SuggestPost_SetTimeFormat_Any()]) {
		[self performAddOfferWithSendDate:0];
		return;
	}
	self.suggestPostMessageIdForSchedule = self.suggestedPostMessageId;
	[self showSchedulePicker];
}

- (void)performAddOfferWithSendDate:(int64_t)sendDate {
	int64_t messageId = self.suggestedPostMessageId;
	int64_t starCount = self.suggestPostStarCount;
	if (!messageId)
		return;
	int64_t chatId = self.chatId;
	__weak typeof(self) weakSelf = self;
	[TGMessageService addOfferForMessage:messageId
						inChat:chatId
					 starCount:starCount
					  sendDate:sendDate
					completion:^(TDError *error) {
						TGChatViewController *strongSelf = weakSelf;
						if (!strongSelf)
							return;
						if (error) {
							[strongSelf showAlertTitle:@"" message:TGStr_Toast_CouldNotSuggestPost()];
							return;
						}
						[strongSelf reload];
					}];
}

- (void)performDeclineSuggestedPostWithComment:(NSString *)comment {
	int64_t messageId = self.suggestedPostMessageId;
	if (!messageId)
		return;
	int64_t chatId = self.chatId;
	__weak typeof(self) weakSelf = self;
	[TGMessageService declineSuggestedPostWithChatId:chatId messageId:messageId comment:comment completion:^(__unused TDOk *ok, TDError *error) {
									 TGChatViewController *strongSelf = weakSelf;
									 if (!strongSelf)
										 return;
									 if (error) {
										 [strongSelf showAlertTitle:@"" message:TGStr_Toast_CouldNotDeclineSuggestedPost()];
										 return;
									 }
									 [strongSelf reload];
								 }];
}

@end
