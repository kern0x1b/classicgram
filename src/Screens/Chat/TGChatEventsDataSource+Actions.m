#import "TGChatEventsDataSourceInternal.h"

#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGChatEventsFields.h"
#import "TGChatEventsFilterViewController.h"
#import "TGChatEventsSpamViewController.h"
#import "TGChatEventsViewController.h"
#import "TGChatViewController.h"
#import "TGClient.h"
#import "TGMessageService.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+Messages.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTheme.h"

@implementation TGChatEventsDataSource (Actions)

- (NSArray *)reportableEvents {
	NSMutableArray *reportable = [NSMutableArray array];
	for (NSDictionary *event in self.events) {
		if (![TGEventsNumber(event, @"canReportNotSpam") boolValue])
			continue;
		if (TGEventsLongLong(event, @"messageId") == 0)
			continue;
		[reportable addObject:event];
	}
	return reportable;
}

- (void)eventTapped:(NSDictionary *)event identifier:(NSString *)identifier {
	int64_t messageId = (int64_t)TGEventsLongLong(event, @"messageId");
	if (messageId == 0)
		return;
	BOOL canReportNotSpam = [TGEventsNumber(event, @"canReportNotSpam") boolValue];

	NSMutableArray *actions = [NSMutableArray array];
	TGActionSheetAction *jumpAction = [[TGActionSheetAction alloc]
		initWithTitle:TGStr_ChatEvents_GoToMessage()
			   action:@"jump"];
	[actions addObject:jumpAction];
	if (canReportNotSpam) {
		TGActionSheetAction *notSpamAction = [[TGActionSheetAction alloc]
			initWithTitle:TGStr_Conversation_ContextMenuReportFalsePositive()
				   action:@"notSpam"];
		[actions addObject:notSpamAction];
	}
	TGActionSheetAction *cancelAction = [[TGActionSheetAction alloc]
		initWithTitle:TGStr_Common_Cancel()
			   action:@"cancel"
				 type:TGActionSheetActionTypeCancel];
	[actions addObject:cancelAction];

	__weak typeof(self) weakSelf = self;
	self.currentActionSheet = [[TGActionSheet alloc]
		initWithTitle:nil
			  actions:actions
		  actionBlock:^(__unused id target, NSString *action) {
			  __strong typeof(weakSelf) strongSelf = weakSelf;
			  if (!strongSelf)
				  return;
			  strongSelf.currentActionSheet = nil;
			  if ([action isEqualToString:@"jump"])
				  [strongSelf jumpToMessage:messageId];
			  else if ([action isEqualToString:@"notSpam"])
				  [strongSelf reportNotSpamForMessage:messageId];
		  }
			   target:self];
	[self.currentActionSheet tg_showFromRect:[self.controller rectForRowWithIdentifier:identifier]
									  inView:self.controller.tableView];
}

- (void)showAlertWithMessage:(NSString *)message {
	[[[TGAlertView alloc] initWithTitle:nil message:message cancelButtonTitle:TGStr_Common_OK()
						  okButtonTitle:nil
						completionBlock:nil] show];
}

- (void)jumpToMessage:(int64_t)messageId {
	__weak typeof(self) weakSelf = self;
	[TGMessageService messagePropertiesWithChatId:self.controller.chatId
										messageId:messageId
									   completion:^(TDMessageProperties *properties, TDError *error) {
										__strong typeof(weakSelf) strongSelf = weakSelf;
										if (!strongSelf)
											return;
										if (error != nil || !properties) {
											[strongSelf showAlertWithMessage:
													TGStr_ChatEvents_MessageNoLongerInChat()];
											return;
										}
										[strongSelf openChatFocusingMessage:messageId];
									}];
}

- (void)openChatFocusingMessage:(int64_t)messageId {
	UINavigationController *navigation = self.controller.navigationController;
	int64_t chatId = self.controller.chatId;
	for (UIViewController *existing in navigation.viewControllers) {
		if (![existing isKindOfClass:[TGChatViewController class]])
			continue;
		TGChatViewController *chat = (TGChatViewController *)existing;
		if (chat.chatId != chatId)
			continue;
		[navigation popToViewController:existing animated:YES];
		[chat scrollToMessageId:messageId];
		return;
	}

	NSString *chatTitle = self.controller.chatTitle;
	TGChatViewController *controller = [[TGChatViewController alloc] init];
	controller.chatId = chatId;
	controller.chatTitle = chatTitle.length ? chatTitle : TGStr_ChatList_UnnamedChat();
	controller.group = YES;
	controller.focusMessageId = messageId;
	[navigation pushViewController:controller animated:YES];
}

- (void)reportNotSpamForMessage:(int64_t)messageId {
	__weak typeof(self) weakSelf = self;
	TGClient *client = [TGClient shared];
	[client
		reportAntiSpamFalsePositiveForMessage:messageId
									   inChat:self.controller.chatId
								   completion:^(TDError *error) {
									   __strong typeof(weakSelf) strongSelf = weakSelf;
									   if (!strongSelf)
										   return;
									   if (error) {
										   [strongSelf showAlertWithMessage:
			TGStr_ChatEvents_DeletionCouldNotBeReported()];
										   return;
									   }
									   [strongSelf markReported:@[ [NSNumber numberWithLongLong:messageId] ]];
									   [strongSelf showAlertWithMessage:
			TGStr_Group_AdminLog_AntiSpamFalsePositiveReportedText()];
								   }];
}

- (void)spamBannerPressed {
	NSArray *reportable = [self reportableEvents];
	if (!reportable.count)
		return;

	TGChatEventsSpamViewController *controller = [[TGChatEventsSpamViewController alloc]
		initWithEntries:reportable
				 chatId:self.controller.chatId];
	__weak typeof(self) weakSelf = self;
	controller.completion = ^(NSArray *reportedMessageIds) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf markReported:reportedMessageIds];
	};
	[self.controller.navigationController pushViewController:controller animated:YES];
}

- (void)markReported:(NSArray *)messageIds {
	if (!messageIds.count)
		return;
	for (NSInteger index = 0; index < self.events.count; index++) {
		NSDictionary *event = self.events[index];
		NSNumber *messageId = TGEventsNumber(event, @"messageId");
		if (!messageId || ![messageIds containsObject:messageId])
			continue;
		NSMutableDictionary *updated = [NSMutableDictionary dictionaryWithDictionary:event];
		[updated setObject:[NSNumber numberWithBool:NO] forKey:@"canReportNotSpam"];
		[self.events replaceObjectAtIndex:index withObject:updated];
	}
	[self redraw];
}

- (void)presentFilter {
	TGChatEventsFilterViewController *controller = [[TGChatEventsFilterViewController alloc]
		initWithFilters:self.filters
		 administrators:self.administrators
				userIds:self.userIds];
	__weak typeof(self) weakSelf = self;
	controller.completion = ^(NSArray *filters, NSArray *userIds) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.filters = filters;
		strongSelf.userIds = userIds;
		[strongSelf reload];
	};

	UINavigationController *navigation =
		[[UINavigationController alloc] initWithRootViewController:controller];
	[[TGTheme shared] styleNavigationBar:navigation.navigationBar];
	[self.controller presentViewController:navigation animated:YES completion:nil];
}

@end
