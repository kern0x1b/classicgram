#import "TGTopicInfoViewController.h"
#import "TGTopicInfoListBridge.h"
#import "TGTopicInfoModels.h"
#import "TGTopicInfoFields.h"
#import "TGNotificationCatalog.h"
#import "TDError.h"
#import "TGFriendlyError.h"
#import "TGForumTopicService.h"
#import "TGForumsDerivation.h"
#import "TGTopicMuteText.h"
#import "TGTopicsViewControllerInternal.h"
#import "TGTheme.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGClient+Forums.h"
#import "TDLib.h"
#import "TGAlertView.h"
#import "TGSnackbar.h"

@interface TGTopicInfoViewController () <TGTopicInfoListHandler>
@property (nonatomic, strong) TGTopicInfoListBridge *list;
@property (nonatomic, strong) TDForumTopic *topic;
@property (nonatomic, strong) NSArray<TDMessage *> *recent;
@property (nonatomic, copy) NSString *recentErrorText;
@property (nonatomic, strong) id forumTopicObserverToken;
@end

@implementation TGTopicInfoViewController

- (instancetype)init {
	TGTopicInfoListBridge *list = [[TGTopicInfoListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	if ([self respondsToSelector:@selector(setEdgesForExtendedLayout:)])
		self.edgesForExtendedLayout = UIRectEdgeNone;

	[self loadTopic];
	[self loadRecent];

	__weak typeof(self) weakSelf = self;
	self.forumTopicObserverToken = [TGForumTopicDidChange
		observe:^(TGForumTopicDidChangePayload *payload) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (payload.chatId != strongSelf.chatId || payload.topicId != strongSelf.topicId)
				return;
			[strongSelf loadTopic];
			[strongSelf loadRecent];
		}];
}

- (void)dealloc {
	if (self.forumTopicObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.forumTopicObserverToken];
}

- (void)loadModelsWithCompletion:(void (^)(TGTopicInfoModels *container, NSError *error))completion {
	TGTopicInfoModels *container = [self modelsContainer];
	completion(container, nil);
}

- (TGTopicInfoModels *)modelsContainer {
	TGTopicInfoModels *container = [[TGTopicInfoModels alloc] init];
	container.detailRows = [self detailModels];
	container.recentRows = [self recentModels];
	return container;
}

- (void)applyModels {
	TGTopicInfoModels *models = [self modelsContainer];
	self.list.detailRowsModels = models.detailRows;
	self.list.recentRowsModels = models.recentRows;
	[self refreshScreen];
}

- (NSDictionary *)detailRowWithTitle:(NSString *)title detail:(NSString *)value {
	NSMutableDictionary *row = [NSMutableDictionary dictionaryWithCapacity:4];
	row[@"title"] = title;
	row[@"detail"] = value;
	row[@"isEmpty"] = @NO;
	row[@"isRecent"] = @NO;
	return row;
}

- (NSArray *)detailModels {
	NSMutableArray *rows = [NSMutableArray array];
	NSString *name = self.topicName.length ? self.topicName : TGStr_Topics_Info_DefaultTopicName();
	[rows addObject:[self detailRowWithTitle:TGStr_Checkout_Name() detail:name]];

	TDForumTopic *t = self.topic;
	if (!t)
		return rows;
	[rows addObject:[self detailRowWithTitle:TGStr_SecretChat_Status()
									 detail:t.info.isClosed ? TGStr_Topics_Info_Closed() : TGStr_Topics_Info_Open()]];
	if (t.info.isGeneral)
		[rows addObject:[self detailRowWithTitle:TGStr_Topics_Info_GeneralLabel()
										 detail:t.info.isHidden ? TGStr_Topics_Hidden() : TGStr_Topics_Info_Shown()]];
	[rows addObject:[self detailRowWithTitle:TGStr_Topics_Info_PinnedLabel()
									 detail:t.isPinned ? TGStr_Common_Yes() : TGStr_Common_No()]];
	[rows addObject:[self detailRowWithTitle:TGStr_Notifications_Title()
									 detail:TGTopicMuteText(t.notificationSettings.muteFor)]];
	[rows addObject:[self detailRowWithTitle:TGStr_DialogList_Unread()
									 detail:[NSString stringWithFormat:@"%ld", (long)t.unreadCount]]];
	if (t.unreadMentionCount > 0)
		[rows addObject:[self detailRowWithTitle:TGStr_Settings_Mentions()
										 detail:[NSString stringWithFormat:@"%ld", (long)t.unreadMentionCount]]];
	if (t.unreadReactionCount > 0)
		[rows addObject:[self detailRowWithTitle:TGStr_PeerInfo_AllowedReactions_Title()
										 detail:[NSString stringWithFormat:@"%ld", (long)t.unreadReactionCount]]];
	int32_t date = t.lastMessage.date;
	if (date > 0)
		[rows addObject:[self detailRowWithTitle:TGStr_Topics_Info_LastMessageLabel() detail:TGTopicDate(date)]];
	return rows;
}

- (NSArray *)recentModels {
	if (self.recentErrorText.length) {
		return @[@{@"title": self.recentErrorText, @"isEmpty": @YES, @"isRecent": @NO}];
	}
	if (!self.recent.count) {
		return @[@{@"title": TGStr_Conversation_EmptyPlaceholder(), @"isEmpty": @YES, @"isRecent": @NO}];
	}
	NSMutableArray *rows = [NSMutableArray array];
	for (NSUInteger index = 0; index < self.recent.count; index++) {
		TDMessage *message = self.recent[self.recent.count - 1 - index];
		NSString *text = TGForumsMessagePreview(message);
		NSString *when = TGTopicDate(message.date);
		NSString *detail = message.isOutgoing ? TGStr_Topics_Info_YouAtDateFormat(when) : when;
		NSMutableDictionary *row = [NSMutableDictionary dictionaryWithCapacity:4];
		row[@"title"] = text.length ? text : TGStr_Message_File();
		if (detail.length)
			row[@"detail"] = detail;
		row[@"isEmpty"] = @NO;
		row[@"isRecent"] = @YES;
		[rows addObject:row];
	}
	return rows;
}

- (void)loadTopic {
	__weak typeof(self) weakSelf = self;
	[TGForumTopicService forumTopic:self.topicId inChat:self.chatId
					   completion:^(TDForumTopic *topic, TDError *error) {
						   TGTopicInfoViewController *strongSelf = weakSelf;
						   if (!strongSelf)
							   return;
						   if (error) {
							   [[[TGAlertView alloc] initWithTitle:TGStr_Error_Topic_CouldNotLoad() message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()) delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
							   return;
						   }
						   strongSelf.topic = topic;
						   NSString *name = topic.info.name;
						   if (name.length)
							   strongSelf.topicName = name;
						   [strongSelf applyModels];
					   }];
}

- (void)loadRecent {
	__weak typeof(self) weakSelf = self;
	[TGForumTopicService forumTopicHistoryWithChatId:self.chatId forumTopicId:self.topicId fromMessageId:0 limit:5 completion:^(TDMessages *result, TDError *error) {
		TGTopicInfoViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			strongSelf.recentErrorText = TGFriendlyErrorText(error.message, TGStr_Login_UnknownError());
			[strongSelf applyModels];
			return;
		}
		strongSelf.recentErrorText = nil;
		strongSelf.recent = [[result.messages reverseObjectEnumerator] allObjects];
		[strongSelf applyModels];
	}];
}

- (void)unpinAll {
	int64_t chatId = self.chatId;
	int32_t topicId = self.topicId;
	__weak typeof(self) weakSelf = self;
	[TGSnackbar showInView:self.navigationController.view
				   text:TGStr_Topics_PinnedMessagesRemoved()
				seconds:5
				   kind:TGSnackbarKindDestructiveUndo
			   onCommit:^{
				   [TGForumTopicService unpinAllForumTopicMessagesWithChatId:chatId forumTopicId:topicId completion:^(__unused TDOk *ok, TDError *error) {
					   TGTopicInfoViewController *strongSelf = weakSelf;
					   if (!strongSelf)
						   return;
					   if (error) {
						   [[[TGAlertView alloc] initWithTitle:TGStr_Error_Topic_CouldNotUnpinAll() message:nil delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
						   return;
					   }
					   [strongSelf loadTopic];
					   [strongSelf loadRecent];
				   }];
			   }];
}

@end
