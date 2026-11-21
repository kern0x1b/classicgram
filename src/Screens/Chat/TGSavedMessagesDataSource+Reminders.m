#import "TDError.h"
#import "TGMessageModel.h"
#import "TGMessageService.h"
#import "TGSavedMessagesDataSourceInternal.h"

#import "TGActionSheet.h"
#import "TGClient.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+Messages.h"
#import "TGDateUtils.h"
#import "TGLocalization.h"
#import "TGSavedMessagesText.h"
#import "TGSnackbar.h"
#import "TGStrings.h"
#import "TGSettingsService.h"

@implementation TGSavedMessagesDataSource (Reminders)

- (void)reloadReminders {
	int64_t chatId = [TGSettingsService savedMessagesChatId];
	if (!chatId)
		return;

	__weak typeof(self) weakSelf = self;
	[TGMessageService scheduledMessagesInChat:chatId completion:^(NSArray *messages, BOOL failed) {
		TGSavedMessagesDataSource *strongSelf = weakSelf;
		if (!strongSelf || failed)
			return;

		NSMutableArray *clean = [NSMutableArray array];
		if ([messages isKindOfClass:NSArray.class]) {
			for (id message in messages) {
				if ([message isKindOfClass:NSDictionary.class])
					[clean addObject:message];
			}
		}
		strongSelf.reminders = clean;
		[strongSelf redraw];
	}];
}

- (NSString *)titleForReminder:(NSDictionary *)reminder {
	NSString *text = TGSavedShortText(reminder, 24);

	NSTimeInterval when = [reminder[@"sendDate"] doubleValue];
	if (when <= 0)
		return text;

	return [NSString stringWithFormat:@"%@  %@",
		[TGDateUtils stringForDateAndTime:(int)when], text];
}

- (void)showReminders {
	if (self.reminders.count == 0)
		return;

	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:TGStr_ScheduledMessages_RemindersTitle()
													   delegate:self
											  cancelButtonTitle:nil
										 destructiveButtonTitle:nil
											  otherButtonTitles:nil];
	NSInteger shown = MIN((NSInteger)self.reminders.count, 6);
	for (NSInteger i = 0; i < shown; i++)
		[sheet addButtonWithTitle:[self titleForReminder:self.reminders[i]]];

	[sheet addButtonWithTitle:TGStr_Common_Cancel()];
	sheet.cancelButtonIndex = shown;
	sheet.tag = kSavedReminderSheetTag;
	[self showReminderSheet:sheet];
}

- (void)showReminderSheet:(UIActionSheet *)sheet {
	[sheet tg_showFromRect:[self.controller rectForRowWithIdentifier:@"section1_row1"]
					inView:self.controller.tableView];
}

- (void)deleteReminder:(NSDictionary *)reminder {
	int64_t messageId = TGMessageModel(reminder).identifier;
	int64_t chatId = [TGSettingsService savedMessagesChatId];
	if (!messageId || !chatId)
		return;

	NSMutableArray *without = [self.reminders mutableCopy];
	[without removeObject:reminder];
	self.reminders = without;
	[self redraw];

	__weak typeof(self) weakSelf = self;
	[TGSnackbar showInView:self.controller.view
					  text:TGStr_Chat_DeletedForYou()
				   seconds:5
					  kind:TGSnackbarKindDestructiveUndo
				  onCommit:^{
					  [TGMessageService deleteMessagesWithChatId:chatId messageIds:@[ @(messageId) ] revoke:NO completion:^(__unused TDOk *ok, TDError *error) {
												 if (error)
													 [weakSelf reloadReminders];
											 }];
				  }];
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(6.0 * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{ [weakSelf reloadReminders]; });
}

@end
