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

@implementation TGChatViewController (Report)

- (void)reportMessages:(NSArray *)messageIds optionId:(NSData *)optionId {
	[self reportMessages:messageIds optionId:optionId text:@""];
}

- (void)reportMessages:(NSArray *)messageIds optionId:(NSData *)optionId text:(NSString *)text {
	__weak typeof(self) weakSelf = self;
	[TGMessageService reportChatWithChatId:self.chatId
								  optionId:optionId
								messageIds:messageIds
									  text:text
								completion:^(TDReportChatResult *result, TDError *error) {
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (error != nil || result == nil) {
				[strongSelf showAlertTitle:@"" message:TGStr_Report_Failed()];
				return;
			}
			if ([result isKindOfClass:TDReportChatResultOptionRequired.class]) {
				TDReportChatResultOptionRequired *required = (TDReportChatResultOptionRequired *)result;
				if (!required.options.count) {
					[strongSelf showAlertTitle:@"" message:TGStr_Report_Failed()];
					return;
				}
				strongSelf.reportMessageIds = messageIds;
				strongSelf.reportOptions = required.options;
				TGActionSheet *sheetAlloc = [TGActionSheet alloc];
				UIActionSheet *sheet =
					[sheetAlloc initWithTitle:required.title
									  delegate:strongSelf
							 cancelButtonTitle:nil
						destructiveButtonTitle:nil
							 otherButtonTitles:nil];
				for (TDReportOption *option in strongSelf.reportOptions)
					[sheet addButtonWithTitle:option.text];
				sheet.cancelButtonIndex = [sheet addButtonWithTitle:TGStr_Common_Cancel()];
				sheet.tag = kReportSheetTag;
				UIView *anchor = [strongSelf bubbleViewForMessageId:[messageIds.firstObject longLongValue]];
				[sheet tg_showFromRect:anchor.bounds inView:anchor];
				return;
			}
			if ([result isKindOfClass:TDReportChatResultTextRequired.class]) {
				TDReportChatResultTextRequired *required = (TDReportChatResultTextRequired *)result;
				strongSelf.reportMessageIds = messageIds;
				strongSelf.reportTextOptionId = required.optionId;
				strongSelf.reportTextOptional = required.isOptional;
				UIAlertView *askAlloc = [TGAlertView alloc];
				UIAlertView *ask = strongSelf.reportTextOptional
					? [askAlloc initWithTitle:TGStr_ReportPeer_Report()
									   message:TGStr_ShareMenu_Comment()
									  delegate:strongSelf
							 cancelButtonTitle:nil
							 otherButtonTitles:TGStr_PhotoEditor_Skip(), TGStr_MediaPicker_Send(), nil]
					: [askAlloc initWithTitle:TGStr_ReportPeer_Report()
									   message:TGStr_ShareMenu_Comment()
									  delegate:strongSelf
							 cancelButtonTitle:TGStr_Common_Cancel()
							 otherButtonTitles:TGStr_MediaPicker_Send(), nil];
				if ([ask respondsToSelector:@selector(setAlertViewStyle:)])
					ask.alertViewStyle = UIAlertViewStylePlainTextInput;
				ask.tag = kReportTextAlertTag;
				[ask show];
				return;
			}
			if ([result isKindOfClass:TDReportChatResultMessagesRequired.class]) {
				strongSelf.reportSelectionOptionId = optionId;
				[TGSnackbar showInView:strongSelf.view
								   text:TGStr_Report_SelectMessages()
								seconds:3
							   onCommit:nil];
				[strongSelf beginSelectionWithMessage:[messageIds.firstObject longLongValue]];
				return;
			}
			if ([result isKindOfClass:TDReportChatResultOk.class]) {
				[strongSelf showAlertTitle:@"" message:TGStr_Report_Succeed()];
				return;
			}
			[strongSelf showAlertTitle:@"" message:TGStr_Report_Failed()];
		}];
}

@end
