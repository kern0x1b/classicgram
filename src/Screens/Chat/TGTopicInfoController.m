#import "TGTopicInfoController.h"
#import "TGNotificationCatalog.h"
#import "TDError.h"
#import "TGFriendlyError.h"
#import "TGForumTopicService.h"
#import "TGTopicInfoDataSource.h"
#import "TGTopicsViewControllerInternal.h"
#import "TGTheme.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGClient+Forums.h"
#import "TDLib.h"
#import "TGSnackbar.h"

@interface TGTopicInfoController ()

@property (nonatomic, strong) TGTopicInfoDataSource *source;
@property (nonatomic, strong) id forumTopicObserverToken;

@end

@implementation TGTopicInfoController

- (instancetype)init {
	TGTopicInfoDataSource *source = [[TGTopicInfoDataSource alloc] init];
	self = [super initWithBuilder:^{ return TGTopicInfoScreenBuild(source); } style:TGTopicInfoScreenStyle()];
	if (self) {
		self.source = source;
		__weak typeof(self) weakSelf = self;
		source.onUnpinAll = ^{
			[weakSelf unpinAllPressed];
		};
	}
	return self;
}

- (void)viewDidLoad {
	[self syncSource];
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
			if (payload.chatId != self.chatId || payload.topicId != self.topicId)
				return;
			[strongSelf loadTopic];
			[strongSelf loadRecent];
		}];
}

- (void)dealloc {
	if (self.forumTopicObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.forumTopicObserverToken];
}

- (void)syncSource {
	self.source.topicName = self.topicName;
	self.source.canPinMessages = self.canPinMessages;
}

- (void)loadTopic {
	__weak typeof(self) weakSelf = self;
	[TGForumTopicService forumTopic:self.topicId inChat:self.chatId
					   completion:^(TDForumTopic *topic, TDError *error) {
						   TGTopicInfoController *strongSelf = weakSelf;
						   if (!strongSelf)
							   return;
						   if (error) {
							   [TGSnackbar showInView:strongSelf.navigationController.view
								   text:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())
								   seconds:2
								   onCommit:nil];
							   return;
						   }
						   strongSelf.source.topic = topic;
						   NSString *name = topic.info.name;
						   if (name.length)
							   strongSelf.topicName = name;
						   [strongSelf syncSource];
						   [strongSelf refreshScreen];
					   }];
}

- (void)loadRecent {
	__weak typeof(self) weakSelf = self;
	[TGForumTopicService forumTopicHistoryWithChatId:self.chatId forumTopicId:self.topicId fromMessageId:0 limit:5 completion:^(TDMessages *result, TDError *error) {
		TGTopicInfoController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			[TGSnackbar showInView:strongSelf.navigationController.view
				text:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())
				seconds:2
				onCommit:nil];
			return;
		}
		strongSelf.source.recent = [[result.messages reverseObjectEnumerator] allObjects];
		[strongSelf refreshScreen];
	}];
}

- (void)unpinAllPressed {
	int64_t chatId = self.chatId;
	int32_t topicId = self.topicId;
	__weak typeof(self) weakSelf = self;
	[TGSnackbar showInView:self.navigationController.view
					   text:TGStr_Topics_PinnedMessagesRemoved()
					seconds:5
					   kind:TGSnackbarKindDestructiveUndo
				   onCommit:^{
					   [TGForumTopicService unpinAllForumTopicMessagesWithChatId:chatId forumTopicId:topicId completion:^(__unused TDOk *ok, TDError *error) {
						   TGTopicInfoController *strongSelf = weakSelf;
						   if (!strongSelf)
							   return;
						   if (error) {
							   [TGSnackbar showInView:strongSelf.navigationController.view
												 text:TGStr_Chat_CouldNotUnpinAllMessages()
											  seconds:2
											 onCommit:nil];
							   return;
						   }
						   [strongSelf loadTopic];
						   [strongSelf loadRecent];
					   }];
				   }];
}

@end
