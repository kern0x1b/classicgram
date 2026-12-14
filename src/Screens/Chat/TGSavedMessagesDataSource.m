#import "TGSavedMessagesDataSourceInternal.h"
#import "TGSavedMessagesModels.h"

#import "TGClient.h"
#import "TGClient+Notifications.h"
#import "TGClient+SavedMessages.h"
#import "TGDateUtils.h"
#import "TGIcons.h"
#import "TGLocalization.h"
#import "TGSavedMessagesText.h"
#import "TGMessagePresentation.h"
#import "TGSearchDerivation.h"
#import "TGSingleLinePreview.h"
#import "TGStrings.h"
#import "TGStringTruncation.h"
#import "TGTableChatRowData.h"
#import "TGTableMessageRowData.h"
#import "TGSavedRow.h"
#import "TGPopupMenu.h"
#import "TGMessageService.h"

const CGFloat kSavedAvatar = 56.0f;
const NSInteger kSavedTopicPage = 40;
const NSInteger kSavedMessagePage = 60;
const NSInteger kSavedScopeChats = 0;
const NSInteger kSavedDeleteAlertTag = 71;
const NSInteger kSavedRangeAlertTag = 72;
const NSInteger kSavedReminderSheetTag = 75;
const NSInteger kSavedModeSheetTag = 76;
const NSInteger kSavedReminderMenuSheetTag = 77;

static const CGFloat kSavedEmptyInset = 88.0f;
static const CGFloat kSavedEmptyMinimumHeight = 160.0f;
static const CGFloat kSavedEmptyIconSide = 66.0f;

NSArray *TGSavedScopeTitles(void) {
	return @[
		TGStr_DialogList_TabTitle(),
		TGStr_SharedMedia_CategoryMedia(),
		TGStr_SharedMedia_CategoryDocs(),
		TGStr_SharedMedia_CategoryOther(),
		TGStr_SharedMedia_CategoryLinks(),
	];
}

NSString *TGSavedDate(NSTimeInterval unix) {
	if (unix <= 0)
		return @"";
	return [TGDateUtils stringForMessageListDate:(int)unix];
}

NSString *TGSavedTopicTitle(TDSavedMessagesTopic *topic) {
	NSString *title = [TGMessageService titleForSavedMessagesTopic:topic];
	return title.length ? title : TGStr_Settings_SavedMessages();
}

@implementation TGSavedMessagesDataSource

- (instancetype)init {
	self = [super init];
	if (self) {
		_topics = @[];
		_topicHits = @[];
		_messageHits = @[];
		_query = @"";
		_reminders = @[];
		_avatars = [NSMutableDictionary dictionary];
		_avatarsRequested = [NSMutableSet set];
		_avatarChatIdsRequested = [NSMutableSet set];
		_chatFileIds = [NSMutableDictionary dictionary];
		_specialAvatars = [NSMutableDictionary dictionary];
	}
	return self;
}

- (void)start {
	[self reloadTopics];
}

- (void)willAppear {
	__weak typeof(self) weakSelf = self;
	[TGMessageService setSavedMessagesTopicsChangedHandler:^{
		[weakSelf applyCachedTopics];
	}];
	if (self.loadedOnce)
		[self applyCachedTopics];
	[self reloadReminders];
}

- (void)didDisappear {
	[TGMessageService setSavedMessagesTopicsChangedHandler:nil];
	[TGPopupMenu dismiss];
}

- (void)resetCaches {
	[self.avatars removeAllObjects];
	[self.avatarsRequested removeAllObjects];
	[self.avatarChatIdsRequested removeAllObjects];
	[self.chatFileIds removeAllObjects];
	[TGMessageService resetSavedMessagesTopicsCache];
}

- (void)redraw {
	if (!self.controller.isViewLoaded)
		return;
	NSDictionary *models = [self modelsByList];
	self.list.topicsModels = models[@"topics"];
	self.list.topicHitsModels = models[@"topicHits"];
	self.list.messageHitsModels = models[@"messageHits"];
	self.list.statusRowsModels = models[@"statusRows"];
	[self.controller refreshScreen];
}

- (NSString *)screenTitle {
	return TGStr_Settings_SavedMessages();
}

- (NSString *)barTitle {
	return self.reordering ? TGStr_Common_Done() : TGStr_Common_More();
}

- (void)barPressed {
	if (self.reordering)
		[self finishReordering];
	else
		[self showModeMenu];
}

- (NSArray *)scopeTitles {
	return TGSavedScopeTitles();
}

- (NSInteger)scopeIndex {
	return kSavedScopeChats;
}

- (void)scopeSelected:(NSInteger)scope {
	[self selectScope:scope];
}

- (void)searchChanged:(NSString *)text {
	NSString *query = text;
	self.query = query;
	self.searchToken++;
	if (!query.length) {
		self.topicHits = @[];
		self.messageHits = @[];
		self.messagesCanLoadMore = NO;
		self.messagesNextId = 0;
		[self reloadForScope];
		return;
	}

	self.topicHits = [self topicsMatchingQuery:query];
	[self redraw];
	[self reloadMessages];
}

- (BOOL)statusLoading {
	return self.query.length
		? (self.messagesLoading && !self.messagesLoadedOnce)
		: (self.loading && !self.loadedOnce);
}

- (BOOL)statusEmpty {
	if (self.query.length)
		return self.topicHits.count == 0 && self.messageHits.count == 0 && self.messagesLoadedOnce;
	return self.topics.count == 0 && self.loadedOnce;
}

- (BOOL)showsReminders {
	return self.reminders.count && !self.query.length;
}

- (NSInteger)reminderCount {
	return (NSInteger)self.reminders.count;
}

- (BOOL)showsTopics {
	return !self.query.length;
}

- (BOOL)showsTopicHits {
	return self.query.length && self.topicHits.count;
}

- (BOOL)showsMessageHits {
	return self.query.length && self.messageHits.count;
}

- (BOOL)showsMessageTail {
	return self.query.length && !self.messageHits.count;
}

- (BOOL)canLoadMoreTopics {
	return [self topicsCanLoadMore];
}

- (BOOL)canLoadMoreMessages {
	return self.messagesCanLoadMore;
}

- (BOOL)showsStatus {
	return [self statusLoading] || [self statusEmpty];
}

- (void)loadModelsWithCompletion:(void (^)(TGSavedMessagesModels *container, NSError *error))completion {
	TGSavedMessagesModels *container = [[TGSavedMessagesModels alloc] init];
	NSDictionary *modelsByList = [self modelsByList];
	container.topics = modelsByList[@"topics"];
	container.topicHits = modelsByList[@"topicHits"];
	container.messageHits = modelsByList[@"messageHits"];
	container.statusRows = modelsByList[@"statusRows"];
	completion(container, nil);
}

- (NSDictionary *)modelsByList {
	return @{
		@"topics" : self.query.length ? @[] : [self rowsForTopics:self.topics],
		@"topicHits" : self.query.length ? [self rowsForTopics:self.topicHits] : @[],
		@"messageHits" : self.query.length ? [self rowsForMessages:self.messageHits] : @[],
		@"statusRows" : [self showsStatus] ? @[ [self statusRow] ] : @[],
	};
}

- (void)selectTopicsModel:(TGSavedRow *)model {
	[self openTopic:model.topic];
}

- (void)selectTopicHitsModel:(TGSavedRow *)model {
	[self openTopic:model.topic];
}

- (void)longPressTopicsModel:(TGSavedRow *)model {
	[self showTopicMenuForTopic:model.topic identifier:[@"section2_" stringByAppendingString:model.identifier]];
}

- (void)longPressTopicHitsModel:(TGSavedRow *)model {
	[self showTopicMenuForTopic:model.topic identifier:[@"section3_" stringByAppendingString:model.identifier]];
}

- (void)selectMessageHitsModel:(TGSavedRow *)model {
	[self openMessageWithId:model.messageId];
}

- (NSArray *)rowsForTopics:(NSArray *)topics {
	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:topics.count];
	for (TDSavedMessagesTopic *topic in topics)
		[rows addObject:[self rowForTopic:topic]];
	return rows;
}

- (NSArray *)rowsForMessages:(NSArray *)presentations {
	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:presentations.count];
	for (TGMessagePresentation *presentation in presentations)
		[rows addObject:[self rowForMessage:presentation]];
	return rows;
}

- (TGSavedRow *)statusRow {
	TGTableMessageRowData *data = [[TGTableMessageRowData alloc] init];
	if ([self statusLoading]) {
		data.title = TGStr_Channel_NotificationLoading();
		data.text = @"";
	} else if (self.query.length) {
		data.image = [self specialImageForKey:@"empty"];
		data.title = TGStr_SharedMedia_SearchNoResults();
		data.text = TGStr_SharedMedia_SearchNoResultsDescription(self.query);
	} else {
		data.image = [self specialImageForKey:@"empty"];
		data.title = TGSavedEmptyTitleForScope(kSavedScopeChats);
		data.text = TGSavedEmptyTextForScope(kSavedScopeChats);
	}
	CGFloat available = self.controller.isViewLoaded
		? self.controller.tableView.bounds.size.height - kSavedEmptyInset
		: 0;
	TGSavedRow *row = [[TGSavedRow alloc] init];
	row.identifier = @"status";
	row.rowData = data;
	row.height = (NSInteger)MAX(kSavedEmptyMinimumHeight, available);
	return row;
}

- (TGSavedRow *)rowForTopic:(TDSavedMessagesTopic *)topic {
	TGTableChatRowData *data = [[TGTableChatRowData alloc] init];
	data.title = TGSavedTopicTitle(topic);
	data.initials = data.title.length ? TGSafeFirstCharacter(data.title).uppercaseString : @"?";
	data.colourId = TGSavedOriginChatId(topic);
	data.photo = [self avatarForTopic:topic];
	data.preview = [self previewForTopic:topic];
	data.date = TGSavedDate(topic.lastMessage.date);
	data.pinned = topic.isPinned;
	data.disclosed = YES;

	TGSavedRow *row = [[TGSavedRow alloc] init];
	row.identifier = [NSString stringWithFormat:@"topic.%lld", topic.identifier];
	row.rowData = data;
	row.topic = topic;
	return row;
}

- (TGSavedRow *)rowForMessage:(TGMessagePresentation *)presentation {
	TDMessage *message = presentation.message;

	NSString *text = TGSearchTextForContent(message.content);
	NSString *kindLabel = TGSavedKindLabel(message.content.typeName);
	BOOL hasText = text.length > 0;
	NSString *title = hasText
		? text
		: (kindLabel.length ? kindLabel : TGStr_PeerInfo_PaneMedia());

	NSString *stamp = TGSavedDate(message.date);
	NSString *detail = (kindLabel.length && ![kindLabel isEqualToString:title]) ? kindLabel : nil;

	TGSavedRow *row = [[TGSavedRow alloc] init];
	row.identifier = [NSString stringWithFormat:@"message.%lld", message.identifier];
	row.title = title;
	row.subtitle = (detail.length && stamp.length)
		? [NSString stringWithFormat:@"%@  %@", detail, stamp]
		: (detail.length ? detail : stamp);
	row.messageId = message.identifier;
	return row;
}

- (UIImage *)specialImageForKey:(NSString *)key {
	UIImage *image = self.specialAvatars[key];
	if (image)
		return image;
	if ([key isEqualToString:@"myNotes"])
		image = [TGIcons myNotesAvatarOfSide:kSavedAvatar];
	else if ([key isEqualToString:@"authorHidden"])
		image = [TGIcons hiddenAuthorAvatarOfSide:kSavedAvatar];
	else
		image = [TGIcons savedMessagesAvatarOfSide:kSavedEmptyIconSide];
	self.specialAvatars[key] = image;
	return image;
}

@end
