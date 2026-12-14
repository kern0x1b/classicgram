#import "TGSavedMessagesTagFilterViewController.h"
#import "TGSavedMessagesTagFilterListBridge.h"
#import "TGSavedMessagesTagFilterModels.h"
#import "TGClient+SavedMessages.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTheme.h"
#import "TGChatViewController.h"
#import "TDLib.h"
#import "TGSettingsService.h"
#import "TGMessageService.h"

static const NSInteger kTagsMessagePageSize = 50;

@interface TGSavedMessagesTagFilterViewController () <TGSavedMessagesTagFilterListHandler>

@property (nonatomic, strong) TGSavedMessagesTagFilterListBridge *list;
@property (nonatomic, copy) NSString *tagTitle;
@property (nonatomic, copy) NSString *tagEmoji;
@property (nonatomic, assign) int64_t tagCustomEmojiId;
@property (nonatomic, assign) int64_t topicId;
@property (nonatomic, assign) BOOL loadingMore;
@property (nonatomic, assign) BOOL exhausted;
@property (nonatomic, assign) int64_t fromMessageId;

@end

@implementation TGSavedMessagesTagFilterViewController

- (instancetype)initWithTagEmoji:(NSString *)emoji topicId:(int64_t)topicId title:(NSString *)title {
	TGSavedMessagesTagFilterListBridge *list = [[TGSavedMessagesTagFilterListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
		_tagEmoji = [emoji copy];
		_topicId = topicId;
		_tagTitle = [title copy];
	}
	return self;
}

- (instancetype)initWithTagCustomEmojiId:(int64_t)customEmojiId topicId:(int64_t)topicId title:(NSString *)title {
	TGSavedMessagesTagFilterListBridge *list = [[TGSavedMessagesTagFilterListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
		_tagCustomEmojiId = customEmojiId;
		_topicId = topicId;
		_tagTitle = [title copy];
	}
	return self;
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

- (void)fetchPageWithCompletion:(void (^)(NSArray<TDMessage *> *messages))completion {
	self.loadingMore = YES;
	__weak typeof(self) weakSelf = self;
	[TGMessageService searchSavedMessagesWithQuery:@""
									tagEmoji:self.tagEmoji
							tagCustomEmojiId:self.tagCustomEmojiId
									 topicId:self.topicId
							   fromMessageId:self.fromMessageId
									   limit:kTagsMessagePageSize
								  completion:^(NSArray<TDMessage *> *messages, int64_t nextFromMessageId) {
									  typeof(self) strongSelf = weakSelf;
									  if (!strongSelf)
										  return;
									  strongSelf.loadingMore = NO;
									  strongSelf.fromMessageId = nextFromMessageId;
									  if (messages.count < kTagsMessagePageSize || !strongSelf.fromMessageId)
										  strongSelf.exhausted = YES;
									  completion(messages);
								  }];
}

- (void)loadModelsWithCompletion:(void (^)(TGSavedMessagesTagFilterModels *container, NSError *error))completion {
	self.exhausted = NO;
	self.fromMessageId = 0;
	__weak typeof(self) weakSelf = self;
	[self fetchPageWithCompletion:^(NSArray<TDMessage *> *messages) {
		if (weakSelf) {
			TGSavedMessagesTagFilterModels *container = [[TGSavedMessagesTagFilterModels alloc] init];
			container.models = messages;
			completion(container, nil);
		}
	}];
}

- (void)loadMoreMessages {
	if (self.loadingMore || self.exhausted || !self.list.loaded)
		return;
	__weak typeof(self) weakSelf = self;
	[self fetchPageWithCompletion:^(NSArray<TDMessage *> *messages) {
		typeof(self) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (messages.count) {
			NSMutableArray *combined = [NSMutableArray arrayWithArray:strongSelf.list.models ?: @[]];
			[combined addObjectsFromArray:messages];
			strongSelf.list.models = combined;
		}
		[strongSelf refreshScreen];
	}];
}

- (BOOL)canLoadMore {
	return !self.exhausted;
}

- (NSString *)screenTitle {
	return self.tagTitle.length ? self.tagTitle : TGStr_VoiceOver_MessageSelectionButtonTag();
}

- (void)selectModel:(TDMessage *)model {
	[self openMessageWithId:model.identifier];
}

- (void)openMessageWithId:(int64_t)messageId {
	int64_t chatId = [TGSettingsService savedMessagesChatId];
	if (!messageId || !chatId)
		return;

	TGChatViewController *chat = [[TGChatViewController alloc] init];
	chat.chatId = chatId;
	chat.chatTitle = TGStr_Settings_SavedMessages();
	chat.focusMessageId = messageId;
	if (self.topicId != 0) {
		chat.savedTopicId = self.topicId;
		TDSavedMessagesTopic *topic = [TGMessageService cachedSavedMessagesTopic:self.topicId];
		chat.savedTopicOriginChatId = TGSavedOriginChatId(topic);
		if (self.tagTitle.length)
			chat.chatTitle = self.tagTitle;
	}
	[self.navigationController pushViewController:chat animated:YES];
}

@end
