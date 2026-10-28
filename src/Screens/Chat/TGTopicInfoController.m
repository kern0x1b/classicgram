#import "TGTopicInfoController.h"
#import "TDError.h"
#import "TGFriendlyError.h"
#import "TGTopicInfoDataSource.h"
#import "TGTopicsViewControllerInternal.h"
#import "TGTheme.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGClient+Forums.h"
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
	self.forumTopicObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGForumTopicDidChangeNotification
					object:nil
					 queue:nil
				usingBlock:^(NSNotification *note) {
					__strong typeof(weakSelf) strongSelf = weakSelf;
					if (!strongSelf)
						return;
					[strongSelf forumTopicChanged:note];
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

- (void)forumTopicChanged:(NSNotification *)note {
	int64_t chatId = [note.userInfo[TGForumTopicChatIdKey] longLongValue];
	int32_t topicId = [note.userInfo[TGForumTopicTopicIdKey] intValue];
	if (chatId != self.chatId || topicId != self.topicId)
		return;
	[self loadTopic];
	[self loadRecent];
}

- (void)loadTopic {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] forumTopic:self.topicId inChat:self.chatId
					   completion:^(NSDictionary *topic, TDError *error) {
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
						   NSString *name = TGTopicString(topic, @"name");
						   if (name.length)
							   strongSelf.topicName = name;
						   [strongSelf syncSource];
						   [strongSelf refreshScreen];
					   }];
}

- (void)loadRecent {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared]
		forumTopicHistoryForChat:self.chatId
						   topic:self.topicId
					 fromMessage:0
						   limit:5
					  completion:^(NSArray *messages, TDError *error) {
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
						  NSMutableArray *clean = [NSMutableArray array];
						  if ([messages isKindOfClass:NSArray.class]) {
							  for (id message in messages) {
								  if ([message isKindOfClass:NSDictionary.class])
									  [clean addObject:message];
							  }
						  }
						  strongSelf.source.recent = clean;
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
					   [[TGClient shared]
						   unpinAllMessagesInForumTopicInChat:chatId
														topic:topicId
												   completion:^(TDError *error) {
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
