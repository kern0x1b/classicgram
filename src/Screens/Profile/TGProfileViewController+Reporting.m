#import "TDLib.h"
#import "TGGroupInfo.h"
#import "TGListBackground.h"
#import "TGBusinessOpenState.h"
#import "TGBusinessOpeningDay.h"
#import "TGProfileViewController.h"
#import "TGProfileViewControllerInternal.h"
#import "TGProfileButtonsCell.h"
#import "TGProfilePermissionsController.h"
#import "TGProfileStatisticsViewController.h"
#import "TGProfileBoostsViewController.h"
#import "TGProfileCommonGroupsController.h"
#import "TGProfileLinkJoinsController.h"
#import "TGSupergroupUsernamesViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGProfileService.h"
#import "TGContactsService.h"
#import "TGSecretChatService.h"
#import "TGFlattenContacts.h"
#import "TGFileDownloadService.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGPopupMenu.h"
#import "TGActionSheet.h"
#import "TGDirectMessagesViewController.h"
#import "TGDirectMessagesSettingsViewController.h"
#import "TGForwardPicker.h"
#import "UIView+SafeTint.h"
#import "TGImageDecode.h"
#import "TGGroupCallViewController.h"
#import "TGChatBackgroundViewController.h"
#import "TGChatThemeViewController.h"
#import "TGGroupMembersViewController.h"
#import "TGInviteLinksViewController.h"
#import "TGChatEventsViewController.h"
#import "TGChatViewController.h"
#import "TGContactsViewController.h"
#import "TGStoriesViewController.h"
#import "TGLazyFramework.h"
#import <AVFoundation/AVFoundation.h>
#import <AddressBook/AddressBook.h>
#import <ImageIO/ImageIO.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreText/CoreText.h>
#import "TGEmoji.h"
#import "TGDateLabel.h"
#import "TGDateUtils.h"
#import "TGAlertView.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGImageRender.h"
#import "TGProfileViewController+Reporting.h"

@implementation TGProfileViewController (Reporting)

- (void)reportUser {
	if (!self.userId)
		return;
	if (self.chatId) {
		self.reportChatId = self.chatId;
		[self reportGroupWithOption:nil text:nil];
		return;
	}
	__weak typeof(self) weakSelf = self;
	[TGProfileService reportUserWithId:self.userId optionId:nil text:nil chatCompletion:^(int64_t chatId) {
		TGProfileViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!chatId) {
			[strongSelf showToast:TGStr_Toast_CouldNotOpenReport()];
			return;
		}
		strongSelf.reportChatId = chatId;
	} reportCompletion:^(TDReportChatResult *result, TDError *error) {
		TGProfileViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf handleReportResult:result error:error];
	}];
}

- (void)reportGroupWithOption:(NSData *)optionId text:(NSString *)text {
	int64_t target = self.reportChatId ? self.reportChatId : self.chatId;
	if (!target) {
		[self showToast:TGStr_Toast_CouldNotSendReport()];
		return;
	}
	__weak typeof(self) weakSelf = self;
	[TGProfileService reportGroup:target optionId:optionId text:text
					   completion:^(TDReportChatResult *result, TDError *error) {
						   [weakSelf handleReportResult:result error:error];
					   }];
}

- (void)handleReportResult:(TDReportChatResult *)result error:(TDError *)error {
	if (error) {
		[self showToast:TGStr_Toast_CouldNotSendReport()];
		return;
	}
	switch (result.kind) {
		case TDReportChatResultKindReportChatResultOk:
			[self showToast:TGStr_Report_Succeed()];
			return;
		case TDReportChatResultKindReportChatResultOptionRequired: {
			TDReportChatResultOptionRequired *required = (TDReportChatResultOptionRequired *)result;
			[self showReportOptionsSheet:required.options title:required.title];
			return;
		}
		case TDReportChatResultKindReportChatResultTextRequired: {
			TDReportChatResultTextRequired *required = (TDReportChatResultTextRequired *)result;
			[self promptForReportTextWithTitle:nil optionId:required.optionId optional:required.isOptional];
			return;
		}
		case TDReportChatResultKindReportChatResultMessagesRequired:
			[self showToast:TGStr_Report_SelectMessagesInChat()];
			return;
		case TDReportChatResultKindUnknown:
			[self showToast:TGStr_Toast_CouldNotSendReport()];
			return;
	}
}

- (void)showReportOptionsSheet:(NSArray<TDReportOption *> *)options title:(NSString *)title {
	NSMutableArray *usable = [NSMutableArray array];
	for (TDReportOption *option in options) {
		if (option.identifier.length && option.text.length)
			[usable addObject:option];
	}
	if (!usable.count) {
		[self showToast:TGStr_Toast_CouldNotSendReport()];
		return;
	}
	self.reportOptions = usable;
	NSMutableArray *titles = [NSMutableArray array];
	for (TDReportOption *option in usable)
		[titles addObject:option.text];
	NSInteger cancelIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:(TGProfileText(title) ?: TGStr_ReportPeer_Report())
					  delegate:self
				   otherTitles:titles
			  destructiveIndex:-1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:NULL
			 cancelButtonIndex:&cancelIndex];
	sheet.tag = 85;
	[sheet tg_showFromRect:CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1) inView:self.view];
}

- (void)promptForReportTextWithTitle:(NSString *)title optionId:(NSData *)optionId optional:(BOOL)optional {
	self.reportOptionId = optionId;
	self.reportTextOptional = optional;
	NSString *message = TGProfileText(title) ?: TGStr_ReportPeer_ReasonOther_Placeholder();
	UIAlertView *alert = optional
		? [[TGAlertView alloc] initWithTitle:nil
									  message:message
									 delegate:self
							cancelButtonTitle:nil
							otherButtonTitles:TGStr_PhotoEditor_Skip(), TGStr_MediaPicker_Send(), nil]
		: [[TGAlertView alloc] initWithTitle:nil
									  message:message
									 delegate:self
							cancelButtonTitle:TGStr_Common_Cancel()
							otherButtonTitles:TGStr_MediaPicker_Send(), nil];
	alert.tag = 86;
	if ([alert respondsToSelector:@selector(setAlertViewStyle:)])
		alert.alertViewStyle = UIAlertViewStylePlainTextInput;
	[alert show];
}

@end
