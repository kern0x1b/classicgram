#import "TGSavedMessagesDataSourceInternal.h"

#import "TGClient.h"
#import "TGClient+Notifications.h"
#import "TGClient+SavedMessages.h"
#import "TGDateUtils.h"
#import "TGIcons.h"
#import "TGLocalization.h"
#import "TGSavedMessagesText.h"
#import "TGSingleLinePreview.h"
#import "TGStrings.h"
#import "TGStringTruncation.h"
#import "TGTableChatRowData.h"
#import "TGTableMessageRowData.h"
#import "TGTableRow.h"
#import "TGTableSection.h"
#import "TGPopupMenu.h"

const CGFloat kSavedRowHeight = 73.0f;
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

NSString *TGSavedTopicTitle(NSDictionary *topic) {
	NSString *title = topic[@"title"];
	if ([title isKindOfClass:NSString.class] && title.length)
		return title;

	NSString *kind = TGSavedTopicKind(topic);
	if ([kind isEqualToString:@"myNotes"])
		return TGStr_DialogList_MyNotes();
	if ([kind isEqualToString:@"authorHidden"])
		return TGStr_ChatList_AuthorHidden();

	int64_t chatId = [topic[@"chatId"] longLongValue];
	NSString *name = chatId ? [[TGClient shared] titleForChatId:chatId] : nil;
	return name.length ? name : TGStr_Settings_SavedMessages();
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
	[[TGClient shared] setSavedMessagesTopicsChangedHandler:^{
		[weakSelf applyCachedTopics];
	}];
	if (self.loadedOnce)
		[self applyCachedTopics];
	[self reloadReminders];
}

- (void)didDisappear {
	[[TGClient shared] setSavedMessagesTopicsChangedHandler:nil];
	[TGPopupMenu dismiss];
}

- (void)resetCaches {
	[self.avatars removeAllObjects];
	[self.avatarsRequested removeAllObjects];
	[self.avatarChatIdsRequested removeAllObjects];
	[self.chatFileIds removeAllObjects];
	[[TGClient shared] resetSavedMessagesTopicsCache];
}

- (void)redraw {
	if (self.controller.isViewLoaded)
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
	NSString *query = text ?: @"";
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

- (NSArray *)sections {
	NSMutableArray *sections = [NSMutableArray array];
	if (self.reminders.count && !self.query.length)
		[sections addObject:[self reminderSection]];
	[sections addObject:[self topicSection]];
	if (self.query.length)
		[sections addObject:[self messageSection]];
	if ([self statusLoading] || [self statusEmpty])
		[sections addObject:[self statusSection]];
	return sections;
}

- (NSArray *)topicRows {
	return self.query.length ? self.topicHits : self.topics;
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

- (TGTableSection *)reminderSection {
	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"reminders" header:nil footer:nil];
	NSString *title = TGStr_ScheduledMessages_RemindersCount((NSInteger)self.reminders.count);
	[section addRow:[TGTableRow actionRowWithIdentifier:@"reminders" title:title enabled:YES action:^{
		[self showReminders];
	}]];
	return section;
}

- (TGTableSection *)topicSection {
	NSArray *rows = [self topicRows];
	NSString *header = (self.query.length && rows.count) ? TGStr_DialogList_TabTitle() : nil;
	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"topics" header:header footer:nil];
	for (NSDictionary *topic in rows)
		[section addRow:[self rowForTopic:topic]];
	section.hasMore = [self topicsCanLoadMore];
	section.loadMoreAction = ^{
		[self reloadTopics];
	};
	if (!self.query.length)
		section.reorderAction = ^(NSInteger from, NSInteger to) {
			[self moveTopicFrom:from to:to];
		};
	return section;
}

- (TGTableSection *)messageSection {
	NSString *header = self.messageHits.count ? TGStr_DialogList_SearchSectionMessages() : nil;
	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"messages" header:header footer:nil];
	for (NSDictionary *message in self.messageHits)
		[section addRow:[self rowForMessage:message]];
	section.hasMore = self.messagesCanLoadMore;
	section.loadMoreAction = ^{
		[self loadMoreMessages];
	};
	return section;
}

- (TGTableSection *)statusSection {
	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"status" header:nil footer:nil];
	if ([self statusLoading]) {
		[section addRow:[self messageRowWithIdentifier:@"status"
												 title:TGStr_Channel_NotificationLoading()
												  text:@""
												 image:nil]];
		return section;
	}

	UIImage *icon = [self specialImageForKey:@"empty"];
	if (self.query.length) {
		[section addRow:[self messageRowWithIdentifier:@"status"
												 title:TGStr_SharedMedia_SearchNoResults()
												  text:TGStr_SharedMedia_SearchNoResultsDescription(self.query)
												 image:icon]];
	} else {
		[section addRow:[self messageRowWithIdentifier:@"status"
												 title:TGSavedEmptyTitleForScope(kSavedScopeChats)
												  text:TGSavedEmptyTextForScope(kSavedScopeChats)
												 image:icon]];
	}
	return section;
}

- (TGTableRow *)messageRowWithIdentifier:(NSString *)identifier
								   title:(NSString *)title
									text:(NSString *)text
								   image:(UIImage *)image {
	TGTableMessageRowData *data = [[TGTableMessageRowData alloc] init];
	data.image = image;
	data.title = title;
	data.text = text;
	CGFloat available = self.controller.isViewLoaded
		? self.controller.tableView.bounds.size.height - kSavedEmptyInset
		: 0;
	NSInteger height = (NSInteger)MAX(kSavedEmptyMinimumHeight, available);
	return [TGTableRow componentRowWithIdentifier:identifier height:height data:data];
}

- (TGTableRow *)rowForTopic:(NSDictionary *)topic {
	int64_t topicId = [topic[@"id"] longLongValue];
	NSString *identifier = [NSString stringWithFormat:@"topic.%lld", topicId];

	TGTableChatRowData *data = [[TGTableChatRowData alloc] init];
	data.title = TGSavedTopicTitle(topic);
	data.initials = data.title.length ? TGSafeFirstCharacter(data.title).uppercaseString : @"?";
	data.colourId = [topic[@"chatId"] longLongValue];
	data.photo = [self avatarForTopic:topic];
	data.preview = [self previewForTopic:topic];
	data.date = TGSavedDate([topic[@"date"] doubleValue]);
	data.pinned = [topic[@"isPinned"] boolValue];
	data.disclosed = YES;

	TGTableRow *row = [TGTableRow componentRowWithIdentifier:identifier
													  height:(NSInteger)kSavedRowHeight
														data:data];
	return [[row tappedWith:^{
		[self openTopic:topic];
	}] longPressedWith:^{
		[self showTopicMenuForTopic:topic identifier:identifier];
	}];
}

- (TGTableRow *)rowForMessage:(NSDictionary *)message {
	int64_t messageId = [message[@"id"] longLongValue];
	NSString *identifier = [NSString stringWithFormat:@"message.%lld", messageId];

	NSString *text = message[@"text"];
	NSString *kindLabel = TGSavedKindLabel(message[@"kind"]);
	BOOL hasText = [text isKindOfClass:NSString.class] && text.length;
	NSString *title = hasText
		? text
		: (kindLabel.length ? kindLabel : TGStr_PeerInfo_PaneMedia());

	NSString *stamp = TGSavedDate([message[@"date"] doubleValue]);
	NSString *detail = (kindLabel.length && ![kindLabel isEqualToString:title]) ? kindLabel : @"";
	NSString *subtitle = (detail.length && stamp.length)
		? [NSString stringWithFormat:@"%@  %@", detail, stamp]
		: (detail.length ? detail : stamp);

	return [TGTableRow subtitleRowWithIdentifier:identifier title:title subtitle:subtitle action:^{
		[self openMessageWithId:messageId];
	}];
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
