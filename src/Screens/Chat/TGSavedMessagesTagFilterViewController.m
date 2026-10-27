#import "TGClient+ChatManagement.h"
#import "TGClient+SavedMessages.h"
#import "TGSavedMessagesTagFilterViewController.h"
#import "TGSavedMessagesTagFilterScreen.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient.h"
#import "TGTheme.h"
#import "TGDateUtils.h"
#import "TGChatViewController.h"
#import "TGFlattenSavedMessages.h"
#import "TGTableRow.h"

static NSDictionary *TGTagsFlattenMessage(NSDictionary *m) {
	if (![m isKindOfClass:[NSDictionary class]])
		return nil;
	NSString *text = TGSavedPreview(m);
	return @{
		@"id" : m[@"id"] ?: @0,
		@"text" : text,
		@"date" : m[@"date"] ?: @0,
	};
}

static const NSInteger kTagsMessagePageSize = 50;

@interface TGSavedMessagesTagFilterViewController () <TGSavedMessagesTagFilterScreenSource>

@property (nonatomic, strong) NSMutableArray *messages;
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
	__block __weak TGSavedMessagesTagFilterViewController *source = nil;
	self = [super initWithBuilder:^{ return TGSavedMessagesTagFilterScreenBuild(source); } style:TGSavedMessagesTagFilterScreenStyle()];
	if (self) {
		source = self;
		_messages = [NSMutableArray array];
		_tagEmoji = [emoji copy];
		_topicId = topicId;
		_tagTitle = [title copy];
	}
	return self;
}

- (instancetype)initWithTagCustomEmojiId:(int64_t)customEmojiId topicId:(int64_t)topicId title:(NSString *)title {
	__block __weak TGSavedMessagesTagFilterViewController *source = nil;
	self = [super initWithBuilder:^{ return TGSavedMessagesTagFilterScreenBuild(source); } style:TGSavedMessagesTagFilterScreenStyle()];
	if (self) {
		source = self;
		_messages = [NSMutableArray array];
		_tagCustomEmojiId = customEmojiId;
		_topicId = topicId;
		_tagTitle = [title copy];
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self fetchNextPage];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

- (void)fetchNextPage {
	if (self.loadingMore || self.exhausted)
		return;
	self.loadingMore = YES;
	__weak typeof(self) weakSelf = self;
	TGClient *client = [TGClient shared];
	[client searchSavedMessagesWithQuery:@""
								tagEmoji:self.tagEmoji
						tagCustomEmojiId:self.tagCustomEmojiId
								 topicId:self.topicId
						   fromMessageId:self.fromMessageId
								   limit:kTagsMessagePageSize
							  completion:^(NSArray *messages, int64_t nextFromMessageId) {
								  typeof(self) strongSelf = weakSelf;
								  if (!strongSelf)
									  return;
								  strongSelf.loadingMore = NO;
								  for (NSDictionary *raw in messages) {
									  NSDictionary *flat = TGTagsFlattenMessage(raw);
									  if (flat)
										  [strongSelf.messages addObject:flat];
								  }
								  strongSelf.fromMessageId = nextFromMessageId;
								  if (messages.count < kTagsMessagePageSize || !strongSelf.fromMessageId)
									  strongSelf.exhausted = YES;
								  [strongSelf refreshScreen];
							  }];
}

#pragma mark - screen source

- (NSString *)screenTitle {
	return self.tagTitle.length ? self.tagTitle : TGStr_VoiceOver_MessageSelectionButtonTag();
}

- (BOOL)canLoadMore {
	return !self.exhausted;
}

- (void)loadMoreMessages {
	[self fetchNextPage];
}

- (NSArray *)messageRows {
	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:self.messages.count];
	__weak typeof(self) weakSelf = self;
	NSInteger index = 0;
	for (NSDictionary *message in self.messages) {
		NSString *text = message[@"text"];
		if (![text isKindOfClass:[NSString class]] || !text.length)
			text = @"Media";
		int date = [message[@"date"] intValue];
		NSString *detail = date ? [TGDateUtils stringForMessageListDate:date] : @"";
		int64_t messageId = [message[@"id"] longLongValue];
		NSString *identifier = [NSString stringWithFormat:@"message_%ld", (long)index];
		index++;
		TGTableRow *row = [TGTableRow subtitleRowWithIdentifier:identifier
														  title:text
													   subtitle:detail
														 action:^{
															 [weakSelf openMessageWithId:messageId];
														 }];
		row.titleStyle = TGTableTextStyleRegular15;
		[rows addObject:row];
	}
	return rows;
}

#pragma mark - actions

- (void)openMessageWithId:(int64_t)messageId {
	int64_t chatId = [[TGClient shared] savedMessagesChatId];
	if (!messageId || !chatId)
		return;

	TGChatViewController *chat = [[TGChatViewController alloc] init];
	chat.chatId = chatId;
	chat.chatTitle = TGStr_Settings_SavedMessages();
	chat.focusMessageId = messageId;
	if (self.topicId != 0) {
		chat.savedTopicId = self.topicId;
		NSDictionary *topic = [[TGClient shared] cachedSavedMessagesTopic:self.topicId];
		chat.savedTopicOriginChatId = [topic[@"chatId"] longLongValue];
		if (self.tagTitle.length)
			chat.chatTitle = self.tagTitle;
	}
	[self.navigationController pushViewController:chat animated:YES];
}

@end
