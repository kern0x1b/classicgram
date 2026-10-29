#import "TDError.h"
#import "TGScheduledMessagesViewController.h"
#import "TGScheduledMessagesDataSource.h"
#import "TGScheduledMessagesScreen.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTheme.h"
#import "TGClient.h"
#import "TGClient+Messages.h"
#import "TGClient+TDSenders.h"
#import "TGMessageModel.h"
#import "TGSnackbar.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGActionSheet.h"
#import "TGTableScreenLayout.h"

static const NSInteger kItemSheetTag = 71;

@interface TGScheduledMessagesViewController () <UIActionSheetDelegate>
@property (nonatomic, strong) TGScheduledMessagesDataSource *source;
@property (nonatomic, assign) int64_t chosenMessageId;
@property (nonatomic, strong) id messageObserverToken;
@end

@implementation TGScheduledMessagesViewController

- (instancetype)init {
	TGScheduledMessagesDataSource *source = [[TGScheduledMessagesDataSource alloc] init];
	self = [super initWithBuilder:^{ return TGScheduledMessagesScreenBuild(source); } style:TGScheduledMessagesScreenStyle()];
	if (self) {
		self.source = source;
		__weak typeof(self) weakSelf = self;
		source.onSelect = ^(NSDictionary *message) {
			[weakSelf presentActionsForMessage:message];
		};
	}
	return self;
}

- (void)viewDidLoad {
	[self syncSource];
	[super viewDidLoad];
	if ([self respondsToSelector:@selector(setEdgesForExtendedLayout:)])
		self.edgesForExtendedLayout = UIRectEdgeNone;
	self.title = [self screenTitle];
	[self installMessageObserver];
	[self reload];
}

- (NSString *)screenTitle {
	return self.remindersStyle ? TGStr_ScheduledMessages_RemindersTitle() : TGStr_VoiceOver_ScheduledMessages();
}

- (void)syncSource {
	self.source.remindersStyle = self.remindersStyle;
	self.source.previewOfMessage = self.previewOfMessage;
}

- (void)refreshList {
	[self syncSource];
	[self refreshScreen];
}

- (void)refreshScreen {
	[super refreshScreen];
	self.title = [self screenTitle];
}

- (void)installMessageObserver {
	__weak typeof(self) weakSelf = self;
	self.messageObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGMessageDidChangeNotification
					object:nil
					 queue:[NSOperationQueue mainQueue]
				usingBlock:^(NSNotification *note) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		int64_t chatId = [note.userInfo[TGMessageChatIdKey] longLongValue];
		if (chatId != strongSelf.chatId)
			return;
		NSDictionary *message = [note.userInfo[TGMessageDataKey] isKindOfClass:TGMessagePresentation.class] ? [note.userInfo[TGMessageDataKey] flat] : nil;
		int64_t deletedId = [note.userInfo[TGMessageDeletedIdKey] longLongValue];
		if (message && TGMessageModel(message).schedulingState) {
			[strongSelf upsertScheduledMessage:message replacingId:deletedId];
			return;
		}
		if (!deletedId)
			return;
		[strongSelf removeMessageWithId:deletedId];
	}];
}

- (void)upsertScheduledMessage:(NSDictionary *)message replacingId:(int64_t)replacingId {
	int64_t newId = [message[@"id"] isKindOfClass:[NSNumber class]] ? [message[@"id"] longLongValue] : 0;
	NSArray *messages = self.source.messages;
	NSInteger row = -1;
	for (NSInteger i = 0; i < (NSInteger)messages.count; i++) {
		int64_t candidateId = [messages[i][@"id"] longLongValue];
		if (candidateId == replacingId || (newId && candidateId == newId)) {
			row = i;
			break;
		}
	}
	NSMutableArray *updated = [messages mutableCopy] ?: [NSMutableArray array];
	if (row >= 0)
		updated[row] = message;
	else
		[updated addObject:message];
	self.source.messages = updated;
	[self refreshList];
}

- (void)removeMessageWithId:(int64_t)messageId {
	NSArray *messages = self.source.messages;
	NSInteger row = -1;
	for (NSInteger i = 0; i < (NSInteger)messages.count; i++) {
		if ([messages[i][@"id"] longLongValue] == messageId) {
			row = i;
			break;
		}
	}
	if (row < 0)
		return;
	NSMutableArray *remaining = [messages mutableCopy];
	[remaining removeObjectAtIndex:row];
	self.source.messages = remaining;
	[self refreshList];
}

- (void)dealloc {
	if (self.messageObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.messageObserverToken];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
	[self reload];
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] scheduledMessagesInChat:self.chatId
									completion:^(NSArray *found, BOOL failed) {
										__strong typeof(weakSelf) strongSelf = weakSelf;
										if (!strongSelf)
											return;
										strongSelf.source.messages = [found isKindOfClass:[NSArray class]] ? found : @[];
										strongSelf.source.loadFailed = failed;
										strongSelf.source.loaded = YES;
										[strongSelf refreshList];
									}];
}

- (NSDictionary *)messageWithId:(int64_t)messageId {
	if (!messageId)
		return nil;
	for (NSDictionary *m in self.source.messages) {
		if ([m[@"id"] isKindOfClass:[NSNumber class]] && [m[@"id"] longLongValue] == messageId)
			return m;
	}
	return nil;
}

- (BOOL)messageSupportsTextEdit:(NSDictionary *)m {
	NSString *kind = [m[@"kind"] isKindOfClass:[NSString class]] ? m[@"kind"] : nil;
	if (!kind.length)
		return NO;
	if ([kind isEqualToString:@"messageText"])
		return YES;
	return [@[ @"messagePhoto", @"messageVideo", @"messageAnimation",
		@"messageDocument", @"messageAudio", @"messageVoiceNote" ] containsObject:kind];
}

- (void)presentActionsForMessage:(NSDictionary *)m {
	self.chosenMessageId = [m[@"id"] isKindOfClass:[NSNumber class]] ? [m[@"id"] longLongValue] : 0;

	BOOL canEdit = self.onEdit != nil && [self messageSupportsTextEdit:m];
	NSMutableArray *titles = [NSMutableArray arrayWithObject:
		(self.remindersStyle ? TGStr_ScheduledMessages_SendNow() : TGStr_ScheduledMessages_SendMessageNow())];
	if (canEdit)
		[titles addObject:TGStr_Conversation_MessageDialogEdit()];
	[titles addObject:TGStr_ScheduledMessages_EditTime()];
	[titles addObject:TGStr_Common_Delete()];

	NSInteger destructiveButtonIndex, cancelButtonIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:[self.source stampForMessage:m]
					  delegate:self
				   otherTitles:titles
			  destructiveIndex:(NSInteger)titles.count - 1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:&destructiveButtonIndex
			 cancelButtonIndex:&cancelButtonIndex];
	sheet.tag = kItemSheetTag;
	NSIndexPath *path = TGTableScreenIndexPathForIdentifier(self.screen, [TGScheduledMessagesDataSource identifierForMessage:m]);
	[sheet tg_showFromRect:[self.tableView rectForRowAtIndexPath:path] inView:self.tableView];
}

- (void)actionSheet:(UIActionSheet *)sheet clickedButtonAtIndex:(NSInteger)index {
	if (sheet.tag != kItemSheetTag)
		return;
	int64_t messageId = self.chosenMessageId;
	self.chosenMessageId = 0;
	if (index == sheet.cancelButtonIndex)
		return;

	NSDictionary *m = [self messageWithId:messageId];
	if (!m)
		return;

	BOOL canEdit = self.onEdit != nil && [self messageSupportsTextEdit:m];
	NSInteger editIndex = canEdit ? 1 : -1;
	NSInteger rescheduleIndex = canEdit ? 2 : 1;
	NSInteger deleteIndex = rescheduleIndex + 1;

	if (canEdit && index == editIndex) {
		void (^handler)(NSDictionary *) = self.onEdit;
		[self.navigationController popViewControllerAnimated:YES];
		if (handler)
			handler(m);
		return;
	}
	if (index == rescheduleIndex) {
		void (^handler)(int64_t, NSTimeInterval) = self.onReschedule;
		NSTimeInterval sendDate = [m[@"sendDate"] isKindOfClass:[NSNumber class]] ? [m[@"sendDate"] doubleValue] : 0;
		[self.navigationController popViewControllerAnimated:YES];
		if (handler)
			handler(messageId, sendDate);
		return;
	}
	if (index == deleteIndex) {
		[self deleteMessage:messageId];
		return;
	}
	[self sendMessageNow:messageId];
}

- (void)sendMessageNow:(int64_t)messageId {
	__weak typeof(self) weakSelf = self;
	TGClient *client = [TGClient shared];
	[client tdEditMessageSchedulingStateWithChatId:self.chatId messageId:messageId schedulingState:nil completion:^(__unused TDOk *ok, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[TGSnackbar showInView:strongSelf.view
							  text:TGStr_Toast_CouldNotSendScheduledMessage()
						   seconds:3
						  onCommit:nil];
			return;
		}
		[strongSelf reload];
	}];
}

- (void)deleteMessage:(int64_t)messageId {
	if (!messageId)
		return;
	int64_t chatId = self.chatId;
	[self removeMessageWithId:messageId];

	__weak typeof(self) weakSelf = self;
	[TGSnackbar showInView:self.view
					  text:TGStr_Chat_DeletedForYou()
				   seconds:5
					  kind:TGSnackbarKindDestructiveUndo
				  onCommit:^{
					  [[TGClient shared] deleteMessages:@[ @(messageId) ] inChat:chatId
											forEveryone:NO
											 completion:^(TDError *error) {
												 __strong typeof(weakSelf) strongSelf = weakSelf;
												 if (!strongSelf)
													 return;
												 if (error) {
													 [TGSnackbar showInView:strongSelf.view
																	  text:TGStr_Toast_CouldNotDeleteScheduledMessage()
																   seconds:3
																  onCommit:nil];
													 [strongSelf reload];
												 }
											 }];
				  }];
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(6.0 * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{ [weakSelf reload]; });
}

@end
