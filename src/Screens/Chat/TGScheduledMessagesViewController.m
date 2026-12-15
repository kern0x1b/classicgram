#import "TDError.h"
#import "TDLib.h"
#import "TGNotificationCatalog.h"
#import "TGScheduledMessagesViewController.h"
#import "TGScheduledMessagesListBridge.h"
#import "TGScheduledMessagesModels.h"
#import "TGScheduledMessageFields.h"
#import "TGScheduledFooterText.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTheme.h"
#import "TGClient.h"
#import "TGClient+Messages.h"
#import "TGClient+Private.h"
#import "TGMessageService.h"
#import "TGMessageModel.h"
#import "TGMessagePresentation.h"
#import "TGMessagePreview.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGActionSheet.h"
#import "TGTableScreenLayout.h"

static const NSInteger kItemSheetTag = 71;

@interface TGScheduledMessagesViewController () <UIActionSheetDelegate, TGScheduledMessagesListHandler>
@property (nonatomic, strong) TGScheduledMessagesListBridge *list;
@property (nonatomic, copy) NSArray *messages;
@property (nonatomic, assign) BOOL messagesLoaded;
@property (nonatomic, assign) BOOL messagesLoadFailed;
@property (nonatomic, assign) int64_t chosenMessageId;
@property (nonatomic, strong) id messageObserverToken;
@end

@implementation TGScheduledMessagesViewController

- (instancetype)init {
	TGScheduledMessagesListBridge *list = [[TGScheduledMessagesListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
		self.messages = @[];
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	self.title = [self screenTitle];
	[self installMessageObserver];
}

- (NSString *)screenTitle {
	return self.remindersStyle ? TGStr_ScheduledMessages_RemindersTitle() : TGStr_VoiceOver_ScheduledMessages();
}

- (void)refreshScreen {
	[super refreshScreen];
	self.title = [self screenTitle];
}

- (NSString *)footerText {
	return TGScheduledFooterText(self.messagesLoaded, self.messagesLoadFailed, self.messages.count, self.remindersStyle);
}

- (NSString *)previewForMessage:(NSDictionary *)message {
	if (self.previewOfMessage) {
		NSString *made = self.previewOfMessage(message);
		if (made.length)
			return made;
	}
	NSString *text = [TGMessagePresentation presentationOfFlat:message context:TGCurrentFlattenContext()].text;
	if (text.length)
		return text;
	return TGMessageKindLabel(TGMessageModel(message).content.kind) ?: TGStr_Message_Generic();
}

- (NSArray *)enrichedModelsForMessages:(NSArray *)messages {
	NSMutableArray *models = [NSMutableArray arrayWithCapacity:messages.count];
	for (NSDictionary *message in messages) {
		NSMutableDictionary *model = [message mutableCopy];
		model[@"scheduledPreview"] = [self previewForMessage:message] ?: @"";
		[models addObject:model];
	}
	return models;
}

- (void)loadModelsWithCompletion:(void (^)(TGScheduledMessagesModels *container, NSError *error))completion {
	int64_t chatId = self.chatId;
	__weak typeof(self) weakSelf = self;
	[TGMessageService scheduledMessagesInChat:chatId completion:^(NSArray *found, BOOL failed) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf) {
			TGScheduledMessagesModels *container = [[TGScheduledMessagesModels alloc] init];
			completion(container, failed ? [NSError errorWithDomain:@"TGScheduledMessages" code:1 userInfo:nil] : nil);
			return;
		}
		NSArray *messages = found ?: @[];
		strongSelf.messages = messages;
		strongSelf.messagesLoaded = YES;
		strongSelf.messagesLoadFailed = failed;
		TGScheduledMessagesModels *container = [[TGScheduledMessagesModels alloc] init];
		container.models = failed ? nil : [strongSelf enrichedModelsForMessages:messages];
		completion(container, failed ? [NSError errorWithDomain:@"TGScheduledMessages" code:1 userInfo:nil] : nil);
	}];
}

- (void)selectModel:(NSDictionary *)model {
	[self presentActionsForMessage:model];
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	[self.list loadWithCompletion:^(__unused NSError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf refreshScreen];
	}];
}

- (void)installMessageObserver {
	__weak typeof(self) weakSelf = self;
	self.messageObserverToken = [TGMessageDidChange
		observeOnMainQueue:^(TGMessageDidChangePayload *payload) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (payload.chatId != strongSelf.chatId)
			return;
		NSDictionary *message = payload.message ? payload.message.flat : nil;
		int64_t deletedId = payload.deletedId ? [payload.deletedId longLongValue] : 0;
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
	int64_t newId = TGMessageModel(message).identifier;
	NSArray *messages = self.messages;
	NSInteger row = -1;
	for (NSInteger i = 0; i < (NSInteger)messages.count; i++) {
		int64_t candidateId = TGMessageModel(messages[i]).identifier;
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
	self.messages = updated;
	self.list.models = [self enrichedModelsForMessages:updated];
	[self refreshScreen];
}

- (void)removeMessageWithId:(int64_t)messageId {
	NSArray *messages = self.messages;
	NSInteger row = -1;
	for (NSInteger i = 0; i < (NSInteger)messages.count; i++) {
		if (TGMessageModel(messages[i]).identifier == messageId) {
			row = i;
			break;
		}
	}
	if (row < 0)
		return;
	NSMutableArray *remaining = [messages mutableCopy];
	[remaining removeObjectAtIndex:row];
	self.messages = remaining;
	self.list.models = [self enrichedModelsForMessages:remaining];
	[self refreshScreen];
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

- (NSDictionary *)messageWithId:(int64_t)messageId {
	if (!messageId)
		return nil;
	for (NSDictionary *m in self.messages) {
		if (TGMessageModel(m).identifier == messageId)
			return m;
	}
	return nil;
}

- (BOOL)messageSupportsTextEdit:(NSDictionary *)m {
	TDMessageContent *content = TGMessageModel(m).content;
	return [content isKindOfClass:TDMessageText.class] ||
		[content isKindOfClass:TDMessagePhoto.class] ||
		[content isKindOfClass:TDMessageVideo.class] ||
		[content isKindOfClass:TDMessageAnimation.class] ||
		[content isKindOfClass:TDMessageDocument.class] ||
		[content isKindOfClass:TDMessageAudio.class] ||
		[content isKindOfClass:TDMessageVoiceNote.class];
}

- (void)presentActionsForMessage:(NSDictionary *)m {
	self.chosenMessageId = TGMessageModel(m).identifier;

	BOOL canEdit = self.onEdit != nil && [self messageSupportsTextEdit:m];
	NSMutableArray *titles = [NSMutableArray arrayWithObject:
		(self.remindersStyle ? TGStr_ScheduledMessages_SendNow() : TGStr_ScheduledMessages_SendMessageNow())];
	if (canEdit)
		[titles addObject:TGStr_Conversation_MessageDialogEdit()];
	[titles addObject:TGStr_ScheduledMessages_EditTime()];
	[titles addObject:TGStr_Common_Delete()];

	NSInteger destructiveButtonIndex, cancelButtonIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:TGScheduledMessageStamp(m)
					  delegate:self
				   otherTitles:titles
			  destructiveIndex:(NSInteger)titles.count - 1
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:&destructiveButtonIndex
			 cancelButtonIndex:&cancelButtonIndex];
	sheet.tag = kItemSheetTag;
	NSString *identifier = [NSString stringWithFormat:@"section1_%@", TGScheduledMessageIdentifier(m)];
	NSIndexPath *path = TGTableScreenIndexPathForIdentifier(self.screen, identifier);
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
	[TGMessageService sendScheduledMessageNowWithChatId:self.chatId messageId:messageId completion:^(__unused TDOk *ok, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[[[TGAlertView alloc] initWithTitle:TGStr_Error_Schedule_CouldNotSend() message:nil delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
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
					  [TGMessageService deleteMessagesWithChatId:chatId messageIds:@[ @(messageId) ] revoke:NO completion:^(__unused TDOk *ok, TDError *error) {
												 __strong typeof(weakSelf) strongSelf = weakSelf;
												 if (!strongSelf)
													 return;
												 if (error) {
													 [[[TGAlertView alloc] initWithTitle:TGStr_Error_Schedule_CouldNotDelete() message:nil delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
													 [strongSelf reload];
												 }
											 }];
				  }
					onUndo:^{
						  [weakSelf reload];
					  }];
}

@end
