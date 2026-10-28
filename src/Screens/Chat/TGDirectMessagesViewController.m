#import "TGDirectMessagesViewController.h"
#import "TGDirectMessagesScreen.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGChatViewController.h"
#import "TGClient+DirectMessages.h"
#import "TGClient+Notifications.h"
#import "TDLib.h"
#import "TGDirectMessagesDerivation.h"
#import "TGUserDisplayNameStore.h"
#import "TGTableRow.h"
#import "TGActionSheet.h"
#import "TGDateUtils.h"

static NSString *TGDMTopicDate(NSTimeInterval unix) {
	if (unix <= 0)
		return @"";
	return [TGDateUtils stringForMessageListDate:(int)unix] ?: @"";
}

static NSString *TGDMTopicPartnerName(TDDirectMessagesChatTopic *topic) {
	TDMessageSender *sender = topic.senderId;
	int64_t senderChatId = [sender isKindOfClass:TDMessageSenderChat.class]
		? ((TDMessageSenderChat *)sender).chatId
		: 0;
	if (senderChatId)
		return [[TGClient shared] titleForChatId:senderChatId];
	int64_t senderUserId = [sender isKindOfClass:TDMessageSenderUser.class]
		? ((TDMessageSenderUser *)sender).userId
		: 0;
	return [TGUserDisplayNameStore nameForUserId:senderUserId];
}

@interface TGDirectMessagesViewController () <TGDirectMessagesScreenSource>
@property (nonatomic, strong) NSArray *topics;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, strong) TGActionSheet *currentActionSheet;
@property (nonatomic, strong) id topicsChangedObserverToken;
@end

@implementation TGDirectMessagesViewController

- (instancetype)init {
	__block __weak TGDirectMessagesViewController *source = nil;
	self = [super initWithBuilder:^{ return TGDirectMessagesScreenBuild(source); } style:TGDirectMessagesScreenStyle()];
	if (!self)
		return nil;
	source = self;
	_topics = @[];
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
	self.topicsChangedObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGDirectMessagesChatTopicsUpdatedNotification
					object:nil
					 queue:[NSOperationQueue mainQueue]
				usingBlock:^(NSNotification *note) {
					__strong typeof(weakSelf) strongSelf = weakSelf;
					if (!strongSelf)
						return;
					[strongSelf topicsChanged:note];
				}];

	NSArray *cached = [[TGClient shared] cachedDirectMessagesTopicsForChat:self.chatId];
	self.loaded = cached.count > 0;
	[self reloadFromCache];
	[self performSelector:@selector(loadTimedOut) withObject:nil afterDelay:6.0];
	[[TGClient shared] directMessagesTopicsForChat:self.chatId completion:nil];
}

- (void)loadTimedOut {
	self.loaded = YES;
	[self reloadFromCache];
}

- (void)topicsChanged:(NSNotification *)note {
	if ([note.object isKindOfClass:NSNumber.class] &&
		[note.object longLongValue] != self.chatId)
		return;
	[NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(loadTimedOut) object:nil];
	self.loaded = YES;
	[self reloadFromCache];
}

- (void)reloadFromCache {
	self.topics = [[TGClient shared] cachedDirectMessagesTopicsForChat:self.chatId];
	[self refreshScreen];
}

- (NSString *)screenTitle {
	return self.chatTitle.length ? self.chatTitle : TGStr_Chat_Monoforum_Subtitle();
}

- (BOOL)isLoading {
	return !self.loaded;
}

- (NSArray *)topicRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];
	[self.topics enumerateObjectsUsingBlock:^(TDDirectMessagesChatTopic *topic, NSUInteger index, BOOL *stop) {
		NSString *name = TGDMTopicPartnerName(topic);
		if (!name.length)
			name = TGStr_Community_Request_UnknownRequester();

		NSInteger unread = topic.unreadCount;
		BOOL markedUnread = topic.isMarkedAsUnread;
		NSString *title = (unread > 0 || markedUnread)
			? [NSString stringWithFormat:@"%@ (%ld)", name, (long)MAX(unread, 1)]
			: name;

		NSString *preview = TGDirectMessagesPreviewText(topic.lastMessage);
		NSString *date = TGDMTopicDate(topic.lastMessage.date);
		NSString *subtitle = preview.length && date.length
			? [NSString stringWithFormat:@"%@ · %@", preview, date]
			: (preview.length ? preview : date);

		NSString *identifier = [NSString stringWithFormat:@"topic.%lu", (unsigned long)index];
		TGTableRow *row = [TGTableRow subtitleRowWithIdentifier:identifier
														  title:title
													   subtitle:subtitle
														 action:^{ [weakSelf openTopic:topic]; }];
		row.titleStyle = TGTableTextStyleBold17;
		row.detailStyle = TGTableTextStyleRegular12;
		row.detailLines = 1;
		row.accessoryAction = ^(NSIndexPath *indexPath) {
			[weakSelf presentMenuForTopic:topic atIndexPath:indexPath];
		};
		[rows addObject:row];
	}];
	return rows;
}

- (void)openTopic:(TDDirectMessagesChatTopic *)topic {
	int64_t topicId = topic.identifier;
	if (topicId == 0)
		return;

	NSString *name = TGDMTopicPartnerName(topic);
	TGChatViewController *vc = [[TGChatViewController alloc] init];
	vc.chatId = self.chatId;
	vc.directMessagesTopicId = topicId;
	vc.chatTitle = name.length ? name : TGStr_Community_Request_UnknownRequester();
	vc.group = NO;
	[self.navigationController pushViewController:vc animated:YES];

	if (topic.unreadCount > 0 || topic.isMarkedAsUnread)
		[[TGClient shared] setDirectMessagesTopicInChat:self.chatId topic:topicId
										 markedAsUnread:NO
											 completion:nil];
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

			  TGClient *client = [TGClient shared];
			  if ([action isEqualToString:@"toggleRead"]) {
				  BOOL nowUnread = !topic.isMarkedAsUnread && topic.unreadCount == 0;
				  [client setDirectMessagesTopicInChat:strongSelf.chatId
												 topic:topicId
										markedAsUnread:nowUnread
											completion:nil];
			  } else if ([action isEqualToString:@"toggleUnpaid"]) {
				  BOOL nowCanSendUnpaid = !topic.canSendUnpaidMessages;
				  [client
					  toggleDirectMessagesTopicInChat:strongSelf.chatId
												topic:topicId
								canSendUnpaidMessages:nowCanSendUnpaid
									   refundPayments:NO
										   completion:nil];
			  }
		  }
			   target:self];

	[self.currentActionSheet tg_showFromRect:[self.tableView rectForRowAtIndexPath:indexPath] inView:self.tableView];
}

@end
