#import "TGDirectMessagesViewController.h"
#import "TGNotificationCatalog.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGChatViewController.h"
#import "TGChatService.h"
#import "TGClient+DirectMessages.h"
#import "TDLib.h"
#import "TGActionSheet.h"
#import "TGDirectMessagesFields.h"
#import "TGDirectMessagesListBridge.h"
#import "TGDirectMessagesModels.h"

@interface TGDirectMessagesViewController () <TGDirectMessagesListHandler>
@property (nonatomic, strong) TGDirectMessagesListBridge *list;
@property (nonatomic, strong) TGActionSheet *currentActionSheet;
@property (nonatomic, strong) id topicsChangedObserverToken;
@property (nonatomic, copy) void (^pendingLoad)(TGDirectMessagesModels *container, NSError *error);
@end

static const NSTimeInterval kDirectMessagesLoadTimeout = 6.0;

@implementation TGDirectMessagesViewController

- (instancetype)init {
	TGDirectMessagesListBridge *list = [[TGDirectMessagesListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
	}
	return self;
}

- (void)dealloc {
	if (self.topicsChangedObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.topicsChangedObserverToken];
	[NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(loadTimedOut) object:nil];
}

- (void)viewDidLoad {
	[super viewDidLoad];

	__weak typeof(self) weakSelf = self;
	self.topicsChangedObserverToken = [TGDirectMessagesChatTopicsUpdated observeOnMainQueue:^(TGDirectMessagesChatTopicsUpdatedPayload *payload) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf topicsChanged:payload];
	}];
}

- (void)loadModelsWithCompletion:(void (^)(TGDirectMessagesModels *container, NSError *error))completion {
	self.pendingLoad = completion;
	NSArray *cached = [TGChatService cachedDirectMessagesTopicsForChat:self.chatId];
	if (cached.count)
		[self finishLoadWithTopics:cached];
	[self performSelector:@selector(loadTimedOut) withObject:nil afterDelay:kDirectMessagesLoadTimeout];
	[TGChatService loadDirectMessagesChatTopicsWithChatId:self.chatId limit:100 completion:nil];
}

- (void)finishLoadWithTopics:(NSArray *)topics {
	if (!self.pendingLoad)
		return;
	void (^completion)(TGDirectMessagesModels *container, NSError *error) = self.pendingLoad;
	self.pendingLoad = nil;
	TGDirectMessagesModels *container = [[TGDirectMessagesModels alloc] init];
	container.models = topics;
	completion(container, nil);
}

- (void)loadTimedOut {
	[self finishLoadWithTopics:[TGChatService cachedDirectMessagesTopicsForChat:self.chatId]];
}

- (void)topicsChanged:(TGDirectMessagesChatTopicsUpdatedPayload *)payload {
	if (payload.chatId != self.chatId)
		return;
	[NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(loadTimedOut) object:nil];
	NSArray *topics = [TGChatService cachedDirectMessagesTopicsForChat:self.chatId];
	if (self.pendingLoad) {
		[self finishLoadWithTopics:topics];
		return;
	}
	self.list.models = topics;
	[self refreshScreen];
}

- (NSString *)screenTitle {
	return self.chatTitle.length ? self.chatTitle : TGStr_Chat_Monoforum_Subtitle();
}

- (void)selectModel:(TDDirectMessagesChatTopic *)model {
	[self openTopic:model];
}

- (void)accessoryModel:(TDDirectMessagesChatTopic *)model atIndexPath:(NSIndexPath *)indexPath {
	[self presentMenuForTopic:model atIndexPath:indexPath];
}

- (void)openTopic:(TDDirectMessagesChatTopic *)topic {
	int64_t topicId = topic.identifier;
	if (topicId == 0)
		return;

	NSString *name = TGDirectMessagesTopicPartnerName(topic);
	TGChatViewController *vc = [[TGChatViewController alloc] init];
	vc.chatId = self.chatId;
	vc.directMessagesTopicId = topicId;
	vc.chatTitle = name.length ? name : TGStr_Community_Request_UnknownRequester();
	vc.group = NO;
	[self.navigationController pushViewController:vc animated:YES];

	if (topic.unreadCount > 0 || topic.isMarkedAsUnread)
		[TGChatService setDirectMessagesChatTopicIsMarkedAsUnreadWithChatId:self.chatId topicId:topicId isMarkedAsUnread:NO completion:nil];
}

- (void)presentMenuForTopic:(TDDirectMessagesChatTopic *)topic atIndexPath:(NSIndexPath *)indexPath {
	BOOL canSendUnpaid = topic.canSendUnpaidMessages;
	BOOL markedUnread = topic.isMarkedAsUnread || topic.unreadCount > 0;

	NSString *readTitle = markedUnread
		? TGStr_ChatList_Context_MarkAsRead()
		: TGStr_ChatList_Context_MarkAsUnread();
	NSString *unpaidTitle = canSendUnpaid
		? TGStr_Chat_ReinstatePaidMessages()
		: TGStr_Chat_PaidMessageFee_RemoveFee();

	NSMutableArray *actions = [NSMutableArray array];
	[actions addObject:[[TGActionSheetAction alloc]
						   initWithTitle:readTitle
								  action:@"toggleRead"]];
	[actions addObject:[[TGActionSheetAction alloc]
						   initWithTitle:unpaidTitle
								  action:@"toggleUnpaid"]];
	[actions addObject:[[TGActionSheetAction alloc]
						   initWithTitle:TGStr_Common_Cancel()
								  action:@"cancel"
									type:TGActionSheetActionTypeCancel]];

	__weak typeof(self) weakSelf = self;
	self.currentActionSheet = [[TGActionSheet alloc]
		initWithTitle:nil
			  actions:actions
		  actionBlock:^(id target, NSString *action) {
			  TGDirectMessagesViewController *strongSelf = weakSelf;
			  strongSelf.currentActionSheet = nil;
			  if (!strongSelf)
				  return;
			  int64_t topicId = topic.identifier;
			  if (!topicId || [action isEqualToString:@"cancel"])
				  return;

			  if ([action isEqualToString:@"toggleRead"]) {
				  BOOL nowUnread = !topic.isMarkedAsUnread && topic.unreadCount == 0;
				  [TGChatService setDirectMessagesChatTopicIsMarkedAsUnreadWithChatId:strongSelf.chatId topicId:topicId isMarkedAsUnread:nowUnread completion:nil];
			  } else if ([action isEqualToString:@"toggleUnpaid"]) {
				  BOOL nowCanSendUnpaid = !topic.canSendUnpaidMessages;
				  [TGChatService toggleDirectMessagesChatTopicCanSendUnpaidMessagesWithChatId:strongSelf.chatId topicId:topicId canSendUnpaidMessages:nowCanSendUnpaid refundPayments:NO completion:nil];
			  }
		  }
			   target:self];

	[self.currentActionSheet tg_showFromRect:[self.tableView rectForRowAtIndexPath:indexPath] inView:self.tableView];
}

@end
