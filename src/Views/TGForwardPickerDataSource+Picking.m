#import "TDError.h"
#import "TGForwardPickerDataSourceInternal.h"

#import "TGAlertView.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+Contacts.h"
#import "TGForwardPicker.h"
#import "TGStrings.h"

@implementation TGForwardPickerDataSource (Picking)

- (void)pickRow:(NSDictionary *)row {
	[self.controller.view endEditing:YES];

	if (self.picking)
		return;

	int64_t rowId = [row[@"id"] longLongValue];
	if (rowId == 0)
		return;

	if (self.controller.allowsMultiplePicks) {
		[self togglePickOfRow:row];
		return;
	}

	NSString *title = [self titleForRow:row];
	BOOL quoted = (self.mode == 0) && [row[@"isGroup"] boolValue];
	NSString *message = quoted
		? TGStr_Chat_ForwardToQuoted(title)
		: TGStr_Chat_ForwardTo(title);

	BOOL isContact = (self.mode == 1);
	__weak typeof(self) weakSelf = self;
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:nil message:message
			   cancelButtonTitle:TGStr_Common_No()
				   okButtonTitle:TGStr_Common_Yes()
				 completionBlock:^(bool okButtonPressed) {
					 TGForwardPickerDataSource *strongSelf = weakSelf;
					 if (!strongSelf || !okButtonPressed)
						 return;
					 if (isContact)
						 [strongSelf resolvePrivateChatForUser:rowId];
					 else
						 [strongSelf confirmSendableChat:rowId];
				 }];
	[alert show];
}

- (void)togglePickOfRow:(NSDictionary *)row {
	NSNumber *rowId = [row[@"id"] isKindOfClass:NSNumber.class] ? row[@"id"] : nil;
	if (!rowId)
		return;
	NSMutableArray *picked = [self pickedListForCurrentMode];
	if ([picked containsObject:rowId])
		[picked removeObject:rowId];
	else
		[picked addObject:rowId];
	[self refreshRows];
}

- (void)finishMultiplePicks {
	if (self.picking || ![self pickedCount])
		return;
	self.picking = YES;
	NSMutableArray *chats = [self.pickedChatIds mutableCopy];
	NSMutableArray *users = [self.pickedUserIds mutableCopy];
	[self resolveContacts:users into:chats];
}

- (void)resolveContacts:(NSMutableArray *)users into:(NSMutableArray *)chats {
	if (!users.count) {
		[self checkSendableChats:chats from:0];
		return;
	}
	NSNumber *next = [users objectAtIndex:0];
	[users removeObjectAtIndex:0];
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] privateChatWithUser:[next longLongValue] completion:^(int64_t chatId, TDError *error) {
		TGForwardPickerDataSource *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (chatId != 0 && ![chats containsObject:@(chatId)])
			[chats addObject:@(chatId)];
		[strongSelf resolveContacts:users into:chats];
	}];
}

- (NSString *)titleOfChatId:(int64_t)chatId {
	int64_t savedId = [[TGClient shared] savedMessagesChatId];
	if (savedId != 0 && chatId == savedId)
		return TGSavedMessagesTitle();
	for (NSDictionary *row in self.chats) {
		if (![row isKindOfClass:NSDictionary.class] ||
			[row[@"id"] longLongValue] != chatId)
			continue;
		NSString *title = row[@"title"];
		return [title isKindOfClass:NSString.class] ? title : nil;
	}
	return nil;
}

- (void)checkSendableChats:(NSMutableArray *)chats from:(NSUInteger)index {
	if (index >= chats.count) {
		self.picking = NO;
		if (!chats.count) {
			[self showFailure:TGStr_ForwardPicker_CouldNotOpenChatWithContact()];
			return;
		}
		[self finishWithChats:chats];
		return;
	}
	int64_t chatId = [[chats objectAtIndex:index] longLongValue];
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] canSendInChat:chatId completion:^(BOOL canSend, BOOL isChannel, TDChatPermissions *permissions, NSInteger slowModeSecondsRemaining, BOOL isMember, BOOL topicClosed, TDError *error) {
		TGForwardPickerDataSource *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (canSend && !error && slowModeSecondsRemaining <= 0) {
			[strongSelf checkSendableChats:chats from:index + 1];
			return;
		}
		strongSelf.picking = NO;
		NSString *name = [strongSelf titleOfChatId:chatId];
		NSString *where = name.length
			? [NSString stringWithFormat:@"\"%@\"", name]
			: (isChannel
				   ? TGStr_ForwardPicker_ThatChannel()
				   : TGStr_ForwardPicker_OneOfTheChatsYouPicked());
		if (canSend && slowModeSecondsRemaining > 0) {
			NSInteger seconds = MAX(slowModeSecondsRemaining, (NSInteger)1);
			[strongSelf showFailure:TGStr_ForwardPicker_SlowModeWaitInChatFormat(where, TGStr_MessageTimer_Seconds(seconds))];
			return;
		}
		[strongSelf showFailure:(isChannel
								? TGStr_ForwardPicker_CantPostIn(where)
								: TGStr_ForwardPicker_CantSendMessagesIn(where))];
	}];
}

- (void)resolvePrivateChatForUser:(int64_t)userId {
	self.picking = YES;
	__weak typeof(self) weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(10 * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{
			weakSelf.picking = NO;
		});
	[[TGClient shared] privateChatWithUser:userId completion:^(int64_t chatId, TDError *error) {
		TGForwardPickerDataSource *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.picking = NO;
		if (chatId == 0) {
			[strongSelf showFailure:TGStr_ForwardPicker_CouldNotOpenChatWithContact()];
			return;
		}
		[strongSelf finishWithChat:chatId];
	}];
}

- (void)confirmSendableChat:(int64_t)chatId {
	self.picking = YES;
	__weak typeof(self) weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(10 * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{
			weakSelf.picking = NO;
		});
	[[TGClient shared] canSendInChat:chatId completion:^(BOOL canSend, BOOL isChannel, TDChatPermissions *permissions, NSInteger slowModeSecondsRemaining, BOOL isMember, BOOL topicClosed, TDError *error) {
		TGForwardPickerDataSource *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.picking = NO;
		if (!canSend || error) {
			[strongSelf showFailure:isChannel
					? TGStr_ForwardPicker_CantPostInThisChannel()
					: TGStr_ForwardPicker_CantSendMessagesHere()];
			return;
		}
		[strongSelf finishWithChat:chatId];
	}];
}

- (void)finishWithChat:(int64_t)chatId {
	[self finishWithChats:@[ @(chatId) ]];
}

- (void)finishWithChats:(NSArray *)chatIds {
	TGForwardPicker *controller = self.controller;
	void (^picked)(NSArray *) = controller.onPicked;
	controller.onPicked = nil;
	if (picked && chatIds.count)
		picked(chatIds);
	if (controller.navigationController.topViewController == controller &&
		controller.navigationController.viewControllers.count > 1) {
		[controller.navigationController popViewControllerAnimated:YES];
		return;
	}
	[controller dismissViewControllerAnimated:YES completion:nil];
}

- (void)showFailure:(NSString *)message {
	TGAlertView *alert = [[TGAlertView alloc] initWithTitle:nil message:message
										  cancelButtonTitle:TGStr_Common_OK()
											  okButtonTitle:nil
											completionBlock:nil];
	[alert show];
}

@end
