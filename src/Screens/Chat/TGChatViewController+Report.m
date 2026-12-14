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
				__weak typeof(strongSelf) weakReportSelf = strongSelf;
				NSMutableArray *actions = [NSMutableArray array];
				for (TDReportOption *option in strongSelf.reportOptions)
					[actions addObject:[TGActionSheetAction actionWithTitle:option.text handler:^{
						TGChatViewController *reportSelf = weakReportSelf;
						[reportSelf reportMessages:reportSelf.reportMessageIds optionId:option.identifier];
					}]];
				TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:required.title actions:actions actionBlock:nil target:nil];
				UIView *anchor = [strongSelf bubbleViewForMessageId:[messageIds.firstObject longLongValue]];
				[sheet tg_showFromRect:anchor.bounds inView:anchor];
				return;
			}
			if ([result isKindOfClass:TDReportChatResultTextRequired.class]) {
				TDReportChatResultTextRequired *required = (TDReportChatResultTextRequired *)result;
				strongSelf.reportMessageIds = messageIds;
				strongSelf.reportTextOptionId = required.optionId;
				__weak typeof(strongSelf) weakReportSelf = strongSelf;
				__block __weak TGAlertView *weakAsk = nil;
				TGAlertView *ask = [[TGAlertView alloc] initWithTitle:TGStr_ReportPeer_Report()
					message:TGStr_ShareMenu_Comment()
					cancelButtonTitle:TGStr_Common_Cancel()
					okButtonTitle:TGStr_MediaPicker_Send()
					completionBlock:^(bool okButtonPressed) {
						TGChatViewController *reportSelf = weakReportSelf;
						if (!reportSelf || !okButtonPressed)
							return;
						NSString *text = [weakAsk textFieldAtIndex:0].text;
						[reportSelf reportMessages:reportSelf.reportMessageIds optionId:reportSelf.reportTextOptionId text:text];
					}];
				weakAsk = ask;
				if ([ask respondsToSelector:@selector(setAlertViewStyle:)])
					ask.alertViewStyle = UIAlertViewStylePlainTextInput;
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
