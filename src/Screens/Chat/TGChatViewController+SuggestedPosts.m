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

@implementation TGChatViewController (SuggestedPosts)
- (void)confirmApproveSuggestedPost:(int64_t)messageId price:(NSString *)price senderName:(NSString *)senderName {
	NSString *message = price.length
		? TGStr_Chat_PostApproval_WillPay(price)
		: TGStr_Chat_PostSuggestion_Approve_AdminConfirmationText(senderName.length ? senderName : TGStr_Notification_ForwardFromUnknownUser());
	__weak typeof(self) weakSelf = self;
	TGAlertView *confirm = [[TGAlertView alloc] initWithTitle:TGStr_Chat_PostApproval_Message_ActionApprove()
		message:message
		cancelButtonTitle:TGStr_Common_Cancel()
		okButtonTitle:TGStr_Chat_PostApproval_Message_ActionApprove()
		completionBlock:^(bool okButtonPressed) {
			if (okButtonPressed)
				[weakSelf performApproveSuggestedPost];
		}];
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
	__weak typeof(self) weakSelf = self;
	__block __weak TGAlertView *weakAsk = nil;
	TGAlertView *ask = [[TGAlertView alloc] initWithTitle:TGStr_Chat_PostApproval_Message_ActionReject()
		message:nil
		cancelButtonTitle:TGStr_Common_Cancel()
		okButtonTitle:TGStr_Call_Decline()
		completionBlock:^(bool okButtonPressed) {
			if (!okButtonPressed)
				return;
			NSString *comment = [weakAsk textFieldAtIndex:0].text;
			[weakSelf performDeclineSuggestedPostWithComment:comment];
		}];
	weakAsk = ask;
	if ([ask respondsToSelector:@selector(setAlertViewStyle:)]) {
		ask.alertViewStyle = UIAlertViewStylePlainTextInput;
		[ask textFieldAtIndex:0].placeholder = TGStr_Chat_PostSuggestion_Reject_Placeholder();
	}
	[ask show];
}

- (void)beginSuggestPostForMessageId:(int64_t)messageId currentPrice:(NSString *)priceText {
	self.suggestedPostMessageId = messageId;
	BOOL editing = priceText.length > 0;
	__weak typeof(self) weakSelf = self;
	__block __weak TGAlertView *weakAlert = nil;
	TGAlertView *alert = [[TGAlertView alloc] initWithTitle:(editing ? TGStr_Chat_ContextMenu_SuggestedPost_EditPrice() : TGStr_Chat_ContextMenu_SuggestedPost_Create())
		message:TGStr_Chat_PostSuggestion_Suggest_OfferDescriptionStars(self.chatTitle.length ? self.chatTitle : TGStr_ChatList_UnnamedChat())
		cancelButtonTitle:TGStr_Common_Cancel()
		okButtonTitle:TGStr_Common_Next()
		completionBlock:^(bool okButtonPressed) {
			if (!okButtonPressed)
				return;
			NSString *priceText = [weakAlert textFieldAtIndex:0].text;
			weakSelf.suggestPostStarCount = MAX(0, [priceText longLongValue]);
			[weakSelf showSuggestPostTimingSheet];
		}];
	weakAlert = alert;
	if ([alert respondsToSelector:@selector(setAlertViewStyle:)]) {
		alert.alertViewStyle = UIAlertViewStylePlainTextInput;
		[alert textFieldAtIndex:0].keyboardType = UIKeyboardTypeNumberPad;
		[alert textFieldAtIndex:0].text = @"0";
	}
	[alert show];
}

- (void)showSuggestPostTimingSheet {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *actions = [NSMutableArray array];
	for (NSString *title in @[ TGStr_SuggestPost_SetTimeFormat_Any(), TGStr_SuggestPost_SetTime_Label() ])
		[actions addObject:[TGActionSheetAction actionWithTitle:title handler:^{
			[weakSelf runSuggestPostTimingOption:title];
		}]];
	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:nil actions:actions actionBlock:nil target:nil];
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
