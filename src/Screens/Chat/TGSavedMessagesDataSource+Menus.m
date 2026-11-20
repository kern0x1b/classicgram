#import "TGSavedMessagesDataSourceInternal.h"
#import "TGMessageModel.h"
#import "TGMessageService.h"

#import "TGActionSheet.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGChatViewController.h"
#import "TGChatViewControllerInternal.h"
#import "TGClient.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+Messages.h"
#import "TGClient+SavedMessages.h"
#import "TGClient+TDSenders.h"
#import "TGLocalization.h"
#import "TGPreferences.h"
#import "TGSavedMessagesTagsViewController.h"
#import "TGSavedModeSheetAction.h"
#import "TGStrings.h"
#import "TGAlertView.h"
#import "TGSettingsService.h"

@implementation TGSavedMessagesDataSource (Menus)

- (void)showError:(NSString *)message {
	[[[TGAlertView alloc] initWithTitle:nil message:message delegate:nil
					  cancelButtonTitle:TGStr_Common_OK()
					  otherButtonTitles:nil] show];
}

- (void)showModeMenu {
	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:TGStr_Settings_SavedMessages()
													   delegate:self
											  cancelButtonTitle:nil
										 destructiveButtonTitle:nil
											  otherButtonTitles:nil];
	[sheet addButtonWithTitle:[@"✓ " stringByAppendingString:TGStr_Chat_SavedMessagesModeMenu_ViewAsChats()]];
	[sheet addButtonWithTitle:TGStr_Chat_SavedMessagesModeMenu_ViewAsMessages()];
	[sheet addButtonWithTitle:TGStr_Premium_MessageTags()];
	sheet.cancelButtonIndex = [sheet addButtonWithTitle:TGStr_Common_Cancel()];
	sheet.tag = kSavedModeSheetTag;

	UIBarButtonItem *item = self.controller.navigationItem.rightBarButtonItem;
	if (item && UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad) {
		[sheet showFromBarButtonItem:item animated:YES];
		return;
	}
	[sheet showInView:self.controller.navigationController.view ?: self.controller.view];
}

- (void)openPlainChat {
	int64_t chatId = [TGSettingsService savedMessagesChatId];
	if (!chatId)
		return;

	[TGPreferences setSavedMessagesShowsTopics:NO];

	TGChatViewController *vc = [[TGChatViewController alloc] init];
	vc.chatId = chatId;
	vc.chatTitle = TGStr_Settings_SavedMessages();
	[self presentSavedChat:vc];
}

- (void)openMessageTags {
	[self presentSavedChat:[[TGSavedMessagesTagsViewController alloc] initWithTopicId:0]];
}

- (void)showRangeSheet {
	if (!self.rangeTopicId || self.rangeDayPanel)
		return;

	UIView *host = self.controller.view;
	CGRect b = host.bounds;
	CGFloat panelHeight = 260;
	UIView *panel = [[UIView alloc] initWithFrame:
			CGRectMake(0, b.size.height, b.size.width, panelHeight)];
	panel.backgroundColor = [UIColor whiteColor];
	panel.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin;

	UIToolbar *bar = [[UIToolbar alloc] initWithFrame:CGRectMake(0, 0, b.size.width, 44)];
	bar.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	UIBarButtonItem *cancel = [[UIBarButtonItem alloc]
		initWithBarButtonSystemItem:UIBarButtonSystemItemCancel
							 target:self
							 action:@selector(dismissRangeDayPicker)];
	UIBarButtonItem *space = [[UIBarButtonItem alloc]
		initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace
							 target:nil
							 action:nil];
	UIBarButtonItem *done = [[UIBarButtonItem alloc]
		initWithBarButtonSystemItem:UIBarButtonSystemItemDone
							 target:self
							 action:@selector(commitRangeDayPicker)];
	bar.items = @[ cancel, space, done ];
	[panel addSubview:bar];

	UIDatePicker *picker = [[UIDatePicker alloc] initWithFrame:
			CGRectMake(0, 44, b.size.width, panelHeight - 44)];
	picker.datePickerMode = UIDatePickerModeDate;
	picker.maximumDate = [NSDate date];
	picker.date = [NSDate date];
	picker.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	[panel addSubview:picker];

	self.rangeDayPicker = picker;
	self.rangeDayPanel = panel;
	[host addSubview:panel];
	[UIView animateWithDuration:0.25 animations:^{
		panel.frame = CGRectMake(0, b.size.height - panelHeight, b.size.width, panelHeight);
	}];
}

- (void)dismissRangeDayPicker {
	UIView *panel = self.rangeDayPanel;
	self.rangeDayPanel = nil;
	self.rangeDayPicker = nil;
	self.rangeTopicId = 0;
	if (!panel)
		return;
	CGRect b = self.controller.view.bounds;
	[UIView animateWithDuration:0.25
		animations:^{
			panel.frame = CGRectMake(0, b.size.height, b.size.width, panel.frame.size.height);
		}
		completion:^(BOOL finished) {
			[panel removeFromSuperview];
		}];
}

- (void)commitRangeDayPicker {
	NSDate *chosen = self.rangeDayPicker.date;
	UIView *panel = self.rangeDayPanel;
	self.rangeDayPanel = nil;
	self.rangeDayPicker = nil;
	[panel removeFromSuperview];
	if (!chosen || !self.rangeTopicId)
		return;

	NSCalendar *calendar = [NSCalendar currentCalendar];
	NSDateComponents *parts = [calendar components:
			(NSYearCalendarUnit | NSMonthCalendarUnit | NSDayCalendarUnit)
										  fromDate:chosen];
	NSTimeInterval start = [[calendar dateFromComponents:parts] timeIntervalSince1970];
	self.rangeMinDate = (NSInteger)start;
	self.rangeMaxDate = (NSInteger)start + 86399;

	TGAlertView *alert = [[TGAlertView alloc] initWithTitle:TGStr_MessageCalendar_Title()
													message:TGStr_MessageCalendar_DeleteAlertText(1)
												   delegate:self
										  cancelButtonTitle:TGStr_Common_Cancel()
										  otherButtonTitles:TGStr_MessageCalendar_ClearHistoryForThisDay(), nil];
	alert.tag = kSavedRangeAlertTag;
	[alert show];
}

- (void)clearConfirmedRange {
	int64_t topicId = self.rangeTopicId;
	self.rangeTopicId = 0;
	if (!topicId)
		return;

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] deleteSavedMessagesTopic:topicId
								   messagesFrom:self.rangeMinDate
											 to:self.rangeMaxDate
									 completion:^(BOOL ok) {
										 TGSavedMessagesDataSource *strongSelf = weakSelf;
										 if (!strongSelf)
											 return;
										 if (!ok)
											 [strongSelf showError:TGStr_Topics_CouldNotClearMessages()];
										 [strongSelf applyCachedTopics];
									 }];
}

- (BOOL)reminderSupportsTextEdit:(NSDictionary *)reminder {
	NSString *kind = [reminder[@"kind"] isKindOfClass:NSString.class] ? reminder[@"kind"] : nil;
	if (!kind.length)
		return NO;
	if ([kind isEqualToString:@"messageText"])
		return YES;
	return [@[ @"messagePhoto", @"messageVideo", @"messageAnimation",
		@"messageDocument", @"messageAudio", @"messageVoiceNote" ] containsObject:kind];
}

- (void)presentReminderMenu:(NSDictionary *)reminder {
	if (!reminder)
		return;
	self.actionReminder = reminder;

	BOOL canEdit = [self reminderSupportsTextEdit:reminder];
	NSMutableArray *titles = [NSMutableArray arrayWithObject:TGStr_ScheduledMessages_SendNow()];
	if (canEdit)
		[titles addObject:TGStr_Conversation_MessageDialogEdit()];
	[titles addObject:TGStr_ScheduledMessages_EditTime()];
	[titles addObject:TGStr_Common_Delete()];

	NSInteger destructiveButtonIndex, cancelButtonIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:[self titleForReminder:reminder]
					  delegate:self
				   otherTitles:titles
			  destructiveIndex:(NSInteger)titles.count - 1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:&destructiveButtonIndex
			 cancelButtonIndex:&cancelButtonIndex];
	sheet.tag = kSavedReminderMenuSheetTag;
	[self showReminderSheet:sheet];
}

- (void)openRemindersChatForEditingMessageId:(int64_t)messageId {
	int64_t chatId = [TGSettingsService savedMessagesChatId];
	if (!chatId)
		return;

	TGChatViewController *vc = [[TGChatViewController alloc] init];
	vc.chatId = chatId;
	vc.chatTitle = TGStr_Settings_SavedMessages();
	[self presentSavedChat:vc];

	[[TGClient shared] messageWithId:messageId inChat:chatId completion:^(TGMessagePresentation *presented) {
		NSDictionary *full = presented.flat;
		if (!full)
			return;
		[vc beginEditingScheduledMessage:full messageId:messageId];
	}];
}

- (void)openRemindersChatForReschedulingMessageId:(int64_t)messageId sendDate:(NSTimeInterval)sendDate {
	int64_t chatId = [TGSettingsService savedMessagesChatId];
	if (!chatId)
		return;

	TGChatViewController *vc = [[TGChatViewController alloc] init];
	vc.chatId = chatId;
	vc.chatTitle = TGStr_Settings_SavedMessages();
	[self presentSavedChat:vc];

	dispatch_async(dispatch_get_main_queue(), ^{
		vc.reschedulingMessageId = messageId;
		vc.reschedulingSendDate = sendDate;
		[vc showSchedulePicker];
	});
}

- (void)actionSheet:(UIActionSheet *)sheet clickedButtonAtIndex:(NSInteger)index {
	if (index < 0 || index == sheet.cancelButtonIndex)
		return;

	if (sheet.tag == kSavedModeSheetTag) {
		TGSavedModeSheetAction action = TGSavedModeSheetActionForIndex(index, sheet.cancelButtonIndex);
		if (action == TGSavedModeSheetActionViewAsMessages)
			[self openPlainChat];
		else if (action == TGSavedModeSheetActionMessageTags)
			[self openMessageTags];
		return;
	}

	if (sheet.tag == kSavedReminderSheetTag) {
		if (index >= (NSInteger)self.reminders.count)
			return;
		[self presentReminderMenu:self.reminders[index]];
		return;
	}

	if (sheet.tag == kSavedReminderMenuSheetTag) {
		NSDictionary *reminder = self.actionReminder;
		self.actionReminder = nil;
		if (!reminder)
			return;
		int64_t messageId = TGMessageModel(reminder).identifier;
		int64_t chatId = [TGSettingsService savedMessagesChatId];
		if (!messageId || !chatId)
			return;

		BOOL canEdit = [self reminderSupportsTextEdit:reminder];
		NSInteger editIndex = canEdit ? 1 : -1;
		NSInteger rescheduleIndex = canEdit ? 2 : 1;
		NSInteger deleteIndex = rescheduleIndex + 1;

		if (canEdit && index == editIndex) {
			[self openRemindersChatForEditingMessageId:messageId];
			return;
		}
		if (index == rescheduleIndex) {
			NSTimeInterval sendDate = [reminder[@"sendDate"] isKindOfClass:NSNumber.class]
				? [reminder[@"sendDate"] doubleValue] : 0;
			[self openRemindersChatForReschedulingMessageId:messageId sendDate:sendDate];
			return;
		}
		if (index == deleteIndex) {
			[self deleteReminder:reminder];
			return;
		}

		__weak typeof(self) weakSelf = self;
		[TGMessageService sendScheduledMessageNowWithChatId:chatId messageId:messageId completion:^(__unused TDOk *ok, TDError *error) {
											[weakSelf reloadReminders];
										}];
	}
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
	if (alertView.tag == kSavedRangeAlertTag) {
		if (buttonIndex != alertView.cancelButtonIndex)
			[self clearConfirmedRange];
		else
			self.rangeTopicId = 0;
		return;
	}

	TDSavedMessagesTopic *topic = self.actionTopic;
	self.actionTopic = nil;

	if (alertView.tag != kSavedDeleteAlertTag || buttonIndex == alertView.cancelButtonIndex)
		return;

	int64_t topicId = topic.identifier;
	if (!topicId)
		return;

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] deleteSavedMessagesTopic:topicId completion:^(BOOL ok) {
		TGSavedMessagesDataSource *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (!ok)
			[strongSelf showError:TGStr_Topics_CouldNotDelete()];
		[strongSelf applyCachedTopics];
	}];
}

@end
