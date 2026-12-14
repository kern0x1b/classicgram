#import "TGMessageService.h"
#import "TGMessageModel.h"
#import "TGChatViewController.h"
#import "TGChatViewControllerInternal.h"
#import "TGActionSheet.h"
#import "TGTheme.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"
#import "TGChecklistTasks.h"

@implementation TGChatViewController (Checklist)

- (NSString *)bubbleCell:(TGMessageRowCell *)__unused cell
	checklistTaskTitleAtIndex:(NSUInteger)index
						atRow:(NSInteger)row {
	TGMessagePresentation *m = [self messageAtRow:row];
	NSArray *tasks = m.checklistTasks;
	if (index >= tasks.count)
		return nil;
	id text = tasks[index][@"text"];
	return [text isKindOfClass:NSString.class] ? text : nil;
}

- (BOOL)bubbleCell:(TGMessageRowCell *)__unused cell
	checklistTaskIsCheckedAtIndex:(NSUInteger)index
							atRow:(NSInteger)row {
	TGMessagePresentation *m = [self messageAtRow:row];
	NSArray *tasks = m.checklistTasks;
	if (index >= tasks.count)
		return NO;
	return [tasks[index][@"done"] boolValue];
}

- (NSString *)bubbleCell:(TGMessageRowCell *)__unused cell
	checklistTaskCompletedByAtIndex:(NSUInteger)index
							   atRow:(NSInteger)row {
	TGMessagePresentation *m = [self messageAtRow:row];
	if (!m.checklistOthersCanMark)
		return nil;
	NSArray *tasks = m.checklistTasks;
	if (index >= tasks.count)
		return nil;
	id name = tasks[index][@"completedByName"];
	return [name isKindOfClass:NSString.class] ? name : nil;
}

- (void)promptAddChecklistTaskForRow:(NSInteger)row {
	TGMessagePresentation *m = [self messageAtRow:row];
	int64_t messageId = m.message.identifier;
	if (!messageId)
		return;

	self.checklistAddMessageId = messageId;
	__weak typeof(self) weakSelf = self;
	__block __weak TGAlertView *weakAlert = nil;
	TGAlertView *ask = [[TGAlertView alloc] initWithTitle:TGStr_Chat_Todo_ContextMenu_AddTask()
												  message:nil
										cancelButtonTitle:TGStr_Common_Cancel()
											okButtonTitle:TGStr_Common_Done()
										  completionBlock:^(bool okButtonPressed) {
											  [weakSelf handleChecklistAddAlert:weakAlert okButtonPressed:okButtonPressed];
										  }];
	weakAlert = ask;
	if ([ask respondsToSelector:@selector(setAlertViewStyle:)])
		ask.alertViewStyle = UIAlertViewStylePlainTextInput;
	[ask show];
}

- (void)toggleChecklistTaskAtIndex:(NSUInteger)index atRow:(NSInteger)row {
	TGMessagePresentation *m = [self messageAtRow:row];
	int64_t messageId = m.message.identifier;
	NSArray *tasks = m.checklistTasks;
	if (!messageId || index >= tasks.count)
		return;
	NSDictionary *task = tasks[index];
	int32_t taskId = [task[@"id"] intValue];
	BOOL currentlyDone = [task[@"done"] boolValue];

	__weak typeof(self) weakSelf = self;
	[TGMessageService setChecklistTaskDoneWithChatId:self.chatId
										   messageId:messageId
											  taskId:taskId
												done:!currentlyDone
										  completion:^(__unused TDOk *ok, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[TGSnackbar showInView:strongSelf.view
							   text:TGStr_Toast_CouldNotUpdateChecklistTask()
							seconds:3
						   onCommit:nil];
			return;
		}
		[strongSelf reload];
	}];
}

- (void)handleChecklistAddAlert:(TGAlertView *)alertView okButtonPressed:(bool)okButtonPressed {
	int64_t messageId = self.checklistAddMessageId;
	self.checklistAddMessageId = 0;
	if (!okButtonPressed || !messageId)
		return;
	NSString *text = [self textInAlert:alertView];
	if (!text.length)
		return;

	TGMessagePresentation *m = [self messageAtRow:[self rowForMessageId:messageId]];
	int32_t nextId = TGNextChecklistTaskId(m.checklistTasks);

	__weak typeof(self) weakSelf = self;
	[TGMessageService addChecklistTaskWithChatId:self.chatId
									  messageId:messageId
										 taskId:nextId
										   text:text
									 completion:^(__unused TDOk *ok, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[TGSnackbar showInView:strongSelf.view
							   text:TGStr_Toast_CouldNotAddChecklistTask()
							seconds:3
						   onCommit:nil];
			return;
		}
		[strongSelf reload];
	}];
}

- (void)showChecklistTaskMenuAtIndex:(NSUInteger)index atRow:(NSInteger)row {
	TGMessagePresentation *m = [self messageAtRow:row];
	int64_t messageId = m.message.identifier;
	NSArray *tasks = m.checklistTasks;
	if (!messageId || index >= tasks.count)
		return;

	NSDictionary *task = tasks[index];
	int32_t taskId = [task[@"id"] intValue];
	id text = task[@"text"];
	NSString *taskText = [text isKindOfClass:NSString.class] ? text : nil;

	__weak typeof(self) weakSelf = self;
	[TGMessageService messagePropertiesWithChatId:self.chatId
										messageId:messageId
									   completion:^(TDMessageProperties *properties, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		switch (TGChecklistTaskMenuOutcomeFor(error != nil || !properties, properties.canBeEdited)) {
			case TGChecklistTaskMenuOutcomeOffer:
				[strongSelf presentChecklistTaskMenuForMessage:messageId taskId:taskId text:taskText];
				break;
			case TGChecklistTaskMenuOutcomeHide:
				break;
			case TGChecklistTaskMenuOutcomeFailed:
				[TGSnackbar showInView:strongSelf.view
								   text:TGStr_Toast_CouldNotEditChecklistTask()
								seconds:3
							   onCommit:nil];
				break;
		}
	}];
}

- (void)presentChecklistTaskMenuForMessage:(int64_t)messageId taskId:(int32_t)taskId text:(NSString *)text {
	self.checklistMenuMessageId = messageId;
	self.checklistMenuTaskId = taskId;
	self.checklistMenuTaskText = text;

	TGActionSheetAction *cancel = [[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:nil type:TGActionSheetActionTypeCancel];
	cancel.handler = ^{
		self.checklistMenuMessageId = 0;
		self.checklistMenuTaskId = 0;
		self.checklistMenuTaskText = nil;
	};
	NSArray *actions = @[
		[TGActionSheetAction actionWithTitle:TGStr_Chat_Todo_ContextMenu_EditTask() handler:^{
			[self runChecklistTaskMenuOption:TGStr_Chat_Todo_ContextMenu_EditTask()];
		}],
		[TGActionSheetAction actionWithTitle:TGStr_Chat_Todo_ContextMenu_DeleteTask() handler:^{
			[self runChecklistTaskMenuOption:TGStr_Chat_Todo_ContextMenu_DeleteTask()];
		}],
		cancel
	];
	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:nil actions:actions actionBlock:nil target:nil];
	NSIndexPath *path = [NSIndexPath indexPathForRow:[self rowForMessageId:messageId] inSection:0];
	UITableViewCell *cell = [self.table cellForRowAtIndexPath:path];
	[sheet tg_showFromRect:cell.frame inView:self.table];
}

- (void)runChecklistTaskMenuOption:(NSString *)chosen {
	int64_t messageId = self.checklistMenuMessageId;
	int32_t taskId = self.checklistMenuTaskId;
	NSString *text = self.checklistMenuTaskText;
	self.checklistMenuMessageId = 0;
	self.checklistMenuTaskId = 0;
	self.checklistMenuTaskText = nil;
	if (!messageId || !chosen.length)
		return;

	if ([chosen isEqualToString:TGStr_Chat_Todo_ContextMenu_EditTask()]) {
		self.checklistEditMessageId = messageId;
		self.checklistEditTaskId = taskId;
		[self promptEditChecklistTaskWithText:text];
	} else if ([chosen isEqualToString:TGStr_Chat_Todo_ContextMenu_DeleteTask()]) {
		self.checklistDeleteMessageId = messageId;
		self.checklistDeleteTaskId = taskId;
		[self promptDeleteChecklistTask];
	}
}

- (void)promptEditChecklistTaskWithText:(NSString *)text {
	__weak typeof(self) weakSelf = self;
	__block __weak TGAlertView *weakAlert = nil;
	TGAlertView *ask = [[TGAlertView alloc] initWithTitle:TGStr_Chat_Todo_ContextMenu_EditTask()
												  message:nil
										cancelButtonTitle:TGStr_Common_Cancel()
											okButtonTitle:TGStr_Common_Done()
										  completionBlock:^(bool okButtonPressed) {
											  [weakSelf handleChecklistEditAlert:weakAlert okButtonPressed:okButtonPressed];
										  }];
	weakAlert = ask;
	if ([ask respondsToSelector:@selector(setAlertViewStyle:)])
		ask.alertViewStyle = UIAlertViewStylePlainTextInput;
	if ([ask respondsToSelector:@selector(textFieldAtIndex:)])
		[ask textFieldAtIndex:0].text = text;
	[ask show];
}

- (void)promptDeleteChecklistTask {
	TGActionSheetAction *cancel = [[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Cancel() action:nil type:TGActionSheetActionTypeCancel];
	cancel.handler = ^{
		self.checklistDeleteMessageId = 0;
		self.checklistDeleteTaskId = 0;
	};
	TGActionSheetAction *remove = [[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Delete() action:nil type:TGActionSheetActionTypeDestructive];
	remove.handler = ^{
		[self performDeleteChecklistTask];
	};
	NSArray *actions = @[ remove, cancel ];
	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:nil actions:actions actionBlock:nil target:nil];
	NSInteger row = [self rowForMessageId:self.checklistDeleteMessageId];
	NSIndexPath *path = [NSIndexPath indexPathForRow:row inSection:0];
	UITableViewCell *cell = [self.table cellForRowAtIndexPath:path];
	[sheet tg_showFromRect:cell.frame inView:self.table];
}

- (void)handleChecklistEditAlert:(TGAlertView *)alertView okButtonPressed:(bool)okButtonPressed {
	int64_t messageId = self.checklistEditMessageId;
	int32_t taskId = self.checklistEditTaskId;
	self.checklistEditMessageId = 0;
	self.checklistEditTaskId = 0;
	if (!okButtonPressed || !messageId)
		return;
	NSString *text = [self textInAlert:alertView];
	if (!text.length)
		return;

	TGMessagePresentation *m = [self messageAtRow:[self rowForMessageId:messageId]];
	if (!m)
		return;

	NSString *title = m.checklistTitle;
	if (!title) {
		[TGSnackbar showInView:self.view
						   text:TGStr_Toast_CouldNotEditChecklistTask()
						seconds:3
					   onCommit:nil];
		return;
	}
	NSArray *updated = TGChecklistTasksByReplacingTaskId(m.checklistTasks, taskId, text);

	__weak typeof(self) weakSelf = self;
	[TGMessageService replaceChecklistTasksWithChatId:self.chatId
											messageId:messageId
												tasks:updated
												title:title
										 othersCanAdd:m.checklistOthersCanAdd
										othersCanMark:m.checklistOthersCanMark
										   completion:^(__unused TDMessage *message, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[TGSnackbar showInView:strongSelf.view
							   text:TGStr_Toast_CouldNotEditChecklistTask()
							seconds:3
						   onCommit:nil];
			return;
		}
		[strongSelf reload];
	}];
}

- (void)performDeleteChecklistTask {
	int64_t messageId = self.checklistDeleteMessageId;
	int32_t taskId = self.checklistDeleteTaskId;
	self.checklistDeleteMessageId = 0;
	self.checklistDeleteTaskId = 0;
	if (!messageId)
		return;

	TGMessagePresentation *m = [self messageAtRow:[self rowForMessageId:messageId]];
	if (!m)
		return;

	NSString *title = m.checklistTitle;
	if (!title) {
		[TGSnackbar showInView:self.view
						   text:TGStr_Toast_CouldNotDeleteChecklistTask()
						seconds:3
					   onCommit:nil];
		return;
	}
	NSArray *updated = TGChecklistTasksByRemovingTaskId(m.checklistTasks, taskId);

	__weak typeof(self) weakSelf = self;
	[TGMessageService replaceChecklistTasksWithChatId:self.chatId
											messageId:messageId
												tasks:updated
												title:title
										 othersCanAdd:m.checklistOthersCanAdd
										othersCanMark:m.checklistOthersCanMark
										   completion:^(__unused TDMessage *message, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[TGSnackbar showInView:strongSelf.view
							   text:TGStr_Toast_CouldNotDeleteChecklistTask()
							seconds:3
						   onCommit:nil];
			return;
		}
		[strongSelf reload];
	}];
}

@end
