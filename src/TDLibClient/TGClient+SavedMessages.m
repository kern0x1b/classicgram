#import "TGClient+ChatManagement.h"
#import "TDError.h"
#import "TGClient+SavedMessages.h"
#import "TGClient+Private.h"
#import "TGClient+ChatList.h"
#import "TGClient+Messages.h"
#import "TGClient+TDSenders.h"
#import "TGFlattenSavedMessages.h"
#import "TGSavedMessagesRoute.h"
#import "TGStrings.h"
#import "TGLocalization.h"
#import "TDLib.h"
#import <objc/runtime.h>

static NSMutableDictionary *TGSavedTopics(void) {
	static NSMutableDictionary *topics = nil;
	if (!topics)
		topics = [[NSMutableDictionary alloc] init];
	return topics;
}

static NSInteger TGSavedTopicCount = 0;
static void (^TGSavedTopicsChanged)(void) = nil;

NSString *const TGSavedMessagesTagsDidChangeNotification = @"TGSavedMessagesTagsDidChangeNotification";
NSString *const TGSavedMessagesTagsTopicIdKey = @"TGSavedMessagesTagsTopicIdKey";

static NSMutableDictionary *TGSavedTagLabels(void) {
	static NSMutableDictionary *labels = nil;
	if (!labels)
		labels = [[NSMutableDictionary alloc] init];
	return labels;
}

static NSString *TGSavedTagLookupKey(NSString *emoji, int64_t customEmojiId) {
	if (emoji.length)
		return emoji;
	if (customEmojiId)
		return [NSString stringWithFormat:@"custom:%lld", customEmojiId];
	return nil;
}

static void TGSavedSetTagLabelCache(NSString *emoji, int64_t customEmojiId, NSString *label) {
	NSString *key = TGSavedTagLookupKey(emoji, customEmojiId);
	if (!key)
		return;
	if (label.length)
		[TGSavedTagLabels() setObject:label forKey:key];
	else
		[TGSavedTagLabels() removeObjectForKey:key];
}

static void TGSavedUpdateTagLabelsCache(NSArray<TDSavedMessagesTag *> *tags, int64_t topicId) {
	if (topicId != 0)
		return;
	for (TDSavedMessagesTag *entry in tags) {
		NSString *emoji = nil;
		int64_t customEmojiId = 0;
		if ([entry.tag isKindOfClass:TDReactionTypeEmoji.class])
			emoji = ((TDReactionTypeEmoji *)entry.tag).emoji;
		else if ([entry.tag isKindOfClass:TDReactionTypeCustomEmoji.class])
			customEmojiId = ((TDReactionTypeCustomEmoji *)entry.tag).customEmojiId;
		TGSavedSetTagLabelCache(emoji, customEmojiId, entry.label);
	}
}

static NSMutableSet *TGSavedTitleLookups(void) {
	static NSMutableSet *pending = nil;
	if (!pending)
		pending = [[NSMutableSet alloc] init];
	return pending;
}

int64_t TGSavedOriginChatId(TDSavedMessagesTopic *topic) {
	TDSavedMessagesTopicType *type = topic.type;
	if ([type isKindOfClass:TDSavedMessagesTopicTypeSavedFromChat.class])
		return ((TDSavedMessagesTopicTypeSavedFromChat *)type).chatId;
	return 0;
}

static void TGSavedResolveTopicTitle(TDSavedMessagesTopic *topic) {
	int64_t chatId = TGSavedOriginChatId(topic);
	if (chatId == 0)
		return;
	NSNumber *topicId = @(topic.identifier);
	if ([TGSavedTitleLookups() containsObject:topicId])
		return;
	[TGSavedTitleLookups() addObject:topicId];
	[[TGClient shared] titleForChatId:chatId completion:^(NSString *resolved, TDError *error) {
		[TGSavedTitleLookups() removeObject:topicId];
		if (error || !resolved.length)
			return;
		if (TGSavedTopicsChanged)
			TGSavedTopicsChanged();
	}];
}

static TDReactionType *TGSavedReactionType(NSString *emoji) {
	return [[TDReactionTypeEmoji alloc] initWithEmoji:emoji ?: @""];
}

static TDReactionType *TGSavedCustomEmojiReactionType(long long customEmojiId) {
	return [[TDReactionTypeCustomEmoji alloc] initWithCustomEmojiId:customEmojiId];
}

static void TGSavedReportFailure(TDError *error, NSString *operation) {
	if (error)
		NSLog(@"TGClient: %@ failed: %@", operation, error.message);
}

@interface TGClient (SavedMessagesSwizzle)
- (void)handleUpdate:(NSDictionary *)obj;
- (void)tgsm_handleUpdate:(NSDictionary *)obj;
@end

@implementation TGClient (SavedMessages)

+ (void)load {
	Method original = class_getInstanceMethod(self, @selector(handleUpdate:));
	Method replacement = class_getInstanceMethod(self, @selector(tgsm_handleUpdate:));
	if (original && replacement)
		method_exchangeImplementations(original, replacement);
}

- (void)tgsm_handleUpdate:(NSDictionary *)obj {
	if ([obj isKindOfClass:NSDictionary.class] && ![obj[@"@extra"] isKindOfClass:NSString.class]) {
		switch (TGSavedMessagesUpdateForTypeName(obj[@"@type"])) {
			case TGSavedMessagesUpdateTopic: {
				TDSavedMessagesTopic *topic = [TDUpdateSavedMessagesTopic objectWithJSON:obj].topic;
				if (topic) {
					BOOL isEmptyAndUnpinned = topic.order == 0 && !topic.isPinned;
					if (isEmptyAndUnpinned)
						[TGSavedTopics() removeObjectForKey:@(topic.identifier)];
					else
						[TGSavedTopics() setObject:topic forKey:@(topic.identifier)];
					if (TGSavedTopicsChanged)
						TGSavedTopicsChanged();
					if (!isEmptyAndUnpinned)
						TGSavedResolveTopicTitle(topic);
				}
				break;
			}
			case TGSavedMessagesUpdateTopicCount: {
				TGSavedTopicCount = [TDUpdateSavedMessagesTopicCount objectWithJSON:obj].topicCount;
				if (TGSavedTopicsChanged)
					TGSavedTopicsChanged();
				break;
			}
			case TGSavedMessagesUpdateTags: {
				TDUpdateSavedMessagesTags *update = [TDUpdateSavedMessagesTags objectWithJSON:obj];
				TGSavedUpdateTagLabelsCache(update.tags.tags, update.savedMessagesTopicId);
				[[NSNotificationCenter defaultCenter]
					postNotificationName:TGSavedMessagesTagsDidChangeNotification
								  object:self
								userInfo:@{TGSavedMessagesTagsTopicIdKey : @(update.savedMessagesTopicId)}];
				break;
			}
			case TGSavedMessagesUpdateNone:
				break;
		}
	}
	[self tgsm_handleUpdate:obj];
}

#pragma mark - topics list

- (NSArray<TDSavedMessagesTopic *> *)cachedSavedMessagesTopics {
	NSArray *all = [TGSavedTopics() allValues];
	return [all sortedArrayUsingComparator:^NSComparisonResult(TDSavedMessagesTopic *a, TDSavedMessagesTopic *b) {
		if (a.isPinned != b.isPinned)
			return a.isPinned ? NSOrderedAscending : NSOrderedDescending;
		if (a.order == b.order)
			return NSOrderedSame;
		return a.order > b.order ? NSOrderedAscending : NSOrderedDescending;
	}];
}

- (TDSavedMessagesTopic *)cachedSavedMessagesTopic:(int64_t)topicId {
	return [TGSavedTopics() objectForKey:@(topicId)];
}

- (NSString *)titleForSavedMessagesTopic:(TDSavedMessagesTopic *)topic {
	switch (topic.type.kind) {
		case TDSavedMessagesTopicTypeKindSavedMessagesTopicTypeMyNotes:
			return TGStr_DialogList_MyNotes();
		case TDSavedMessagesTopicTypeKindSavedMessagesTopicTypeAuthorHidden:
			return TGStr_ChatList_AuthorHidden();
		default: {
			int64_t chatId = TGSavedOriginChatId(topic);
			NSString *known = chatId ? [self cachedTitleForChatId:chatId] : nil;
			return known.length ? known : @"";
		}
	}
}

- (NSString *)previewForSavedMessagesTopic:(TDSavedMessagesTopic *)topic {
	return TGSavedPreview(topic.lastMessage) ?: @"";
}

- (NSString *)draftTextForSavedMessagesTopic:(TDSavedMessagesTopic *)topic {
	TDDraftMessageContent *content = topic.draftMessage.content;
	if (![content isKindOfClass:TDDraftMessageContentText.class])
		return @"";
	return ((TDDraftMessageContentText *)content).text.text ?: @"";
}

- (NSInteger)savedMessagesTopicCount {
	return TGSavedTopicCount;
}

- (void)setSavedMessagesTopicsChangedHandler:(void (^)(void))handler {
	TGSavedTopicsChanged = [handler copy];
}

- (void)resetSavedMessagesTopicsCache {
	[TGSavedTopics() removeAllObjects];
	TGSavedTopicCount = 0;
}

- (void)loadSavedMessagesTopicsWithLimit:(NSInteger)limit
							  completion:(void (^)(NSArray<TDSavedMessagesTopic *> *topics))completion {
	if (limit <= 0)
		limit = 100;
	__weak typeof(self) weakSelf = self;
	[self tdLoadSavedMessagesTopicsWithLimit:(int32_t)limit completion:^(TDOk *ok, TDError *error) {
		TGSavedReportFailure(error, @"loadSavedMessagesTopics");
		if (!completion)
			return;
		dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)),
			dispatch_get_main_queue(), ^{
				TGClient *strongSelf = weakSelf;
				completion(strongSelf ? [strongSelf cachedSavedMessagesTopics] : [NSArray array]);
			});
	}];
}

#pragma mark - pinning topics

- (void)setSavedMessagesTopic:(int64_t)topicId
					   pinned:(BOOL)pinned
				   completion:(void (^)(BOOL))completion {
	[self tdToggleSavedMessagesTopicIsPinnedWithSavedMessagesTopicId:topicId isPinned:pinned completion:^(TDOk *ok, TDError *error) {
		TGSavedReportFailure(error, @"toggleSavedMessagesTopicIsPinned");
		if (completion)
			completion(!error);
	}];
}

- (void)setPinnedSavedMessagesTopics:(NSArray *)topicIds
						  completion:(void (^)(BOOL))completion {
	NSMutableArray<NSNumber *> *ids = [NSMutableArray array];
	for (id value in topicIds) {
		if ([value isKindOfClass:NSNumber.class])
			[ids addObject:value];
	}
	[self tdSetPinnedSavedMessagesTopicsWithSavedMessagesTopicIds:ids completion:^(TDOk *ok, TDError *error) {
		TGSavedReportFailure(error, @"setPinnedSavedMessagesTopics");
		if (completion)
			completion(!error);
	}];
}

#pragma mark - deleting

- (void)deleteSavedMessagesTopic:(int64_t)topicId
					  completion:(void (^)(BOOL))completion {
	[self tdDeleteSavedMessagesTopicHistoryWithSavedMessagesTopicId:topicId completion:^(TDOk *ok, TDError *error) {
		TGSavedReportFailure(error, @"deleteSavedMessagesTopicHistory");
		if (!error)
			[TGSavedTopics() removeObjectForKey:@(topicId)];
		if (completion)
			completion(!error);
	}];
}

- (void)deleteSavedMessagesTopic:(int64_t)topicId
					messagesFrom:(NSInteger)minDate
							  to:(NSInteger)maxDate
					  completion:(void (^)(BOOL))completion {
	[self tdDeleteSavedMessagesTopicMessagesByDateWithSavedMessagesTopicId:topicId minDate:(int32_t)minDate maxDate:(int32_t)maxDate completion:^(TDOk *ok, TDError *error) {
		TGSavedReportFailure(error, @"deleteSavedMessagesTopicMessagesByDate");
		if (completion)
			completion(!error);
	}];
}

#pragma mark - tags

- (void)setSavedMessagesTagLabel:(NSString *)label
						forEmoji:(NSString *)emoji
					  completion:(void (^)(BOOL))completion {
	[self tdSetSavedMessagesTagLabelWithTag:TGSavedReactionType(emoji) label:label ?: @"" completion:^(TDOk *ok, TDError *error) {
		TGSavedReportFailure(error, @"setSavedMessagesTagLabel");
		if (!error)
			TGSavedSetTagLabelCache(emoji, 0, label);
		if (completion)
			completion(!error);
	}];
}

- (void)setSavedMessagesTagLabel:(NSString *)label
				forCustomEmojiId:(long long)customEmojiId
					  completion:(void (^)(BOOL))completion {
	[self tdSetSavedMessagesTagLabelWithTag:TGSavedCustomEmojiReactionType(customEmojiId) label:label ?: @"" completion:^(TDOk *ok, TDError *error) {
		TGSavedReportFailure(error, @"setSavedMessagesTagLabel");
		if (!error)
			TGSavedSetTagLabelCache(nil, customEmojiId, label);
		if (completion)
			completion(!error);
	}];
}

- (NSString *)cachedSavedMessagesTagLabelForEmoji:(NSString *)emoji
									 customEmojiId:(int64_t)customEmojiId {
	NSString *key = TGSavedTagLookupKey(emoji, customEmojiId);
	if (!key)
		return nil;
	NSString *label = [TGSavedTagLabels() objectForKey:key];
	return label.length ? label : nil;
}

#pragma mark - pinned message inside Saved Messages

- (void)unpinAllMessagesInSavedTopic:(int64_t)topicId completion:(void (^)(TDError *error))completion {
	int64_t chatId = [self savedMessagesChatId];
	[self pinnedMessagesForChat:chatId thread:0 savedTopic:topicId completion:^(NSArray *pinned, TDError *error) {
		if (error) {
			if (completion)
				completion(error);
			return;
		}
		if (!pinned.count) {
			if (completion)
				completion(nil);
			return;
		}
		dispatch_group_t group = dispatch_group_create();
		__block TDError *firstError = nil;
		for (NSDictionary *message in [pinned valueForKey:@"flat"]) {
			int64_t messageId = [message[@"id"] longLongValue];
			if (!messageId)
				continue;
			dispatch_group_enter(group);
			[self tdUnpinChatMessageWithChatId:chatId messageId:messageId completion:^(__unused TDOk *ok, TDError *unpinError) {
				if (unpinError)
					firstError = firstError ?: unpinError;
				dispatch_group_leave(group);
			}];
		}
		dispatch_group_notify(group, dispatch_get_main_queue(), ^{
			if (completion)
				completion(firstError);
		});
	}];
}

#pragma mark - per-topic drafts

- (void)setSavedMessagesTopic:(int64_t)topicId
					draftText:(NSString *)text
				   completion:(void (^)(BOOL))completion {
	TDDraftMessage *draft = nil;
	if (text.length) {
		TDDraftMessageContentText *content = [[TDDraftMessageContentText alloc]
				  initWithText:[[TDFormattedText alloc] initWithText:text entities:@[]]
			linkPreviewOptions:nil];
		draft = [[TDDraftMessage alloc] initWithReplyTo:nil
												   date:(int32_t)[[NSDate date] timeIntervalSince1970]
												content:content
											   effectId:0
									  suggestedPostInfo:nil];
	}
	[self tdSetChatDraftMessageWithChatId:[self savedMessagesChatId]
								  topicId:[[TDMessageTopicSavedMessages alloc] initWithSavedMessagesTopicId:topicId]
							 draftMessage:draft
							   completion:^(TDOk *ok, TDError *error) {
								   TGSavedReportFailure(error, @"setChatDraftMessage");
								   if (completion)
									   completion(!error);
							   }];
}

#pragma mark - links

- (void)savedMessagesTagsForTopic:(int64_t)topicId
					   completion:(void (^)(NSArray<TDSavedMessagesTag *> *tags))completion {
	[self tdGetSavedMessagesTagsWithSavedMessagesTopicId:topicId completion:^(TDSavedMessagesTags *result, TDError *error) {
		NSArray *tags = result.tags ?: @[];
		TGSavedUpdateTagLabelsCache(tags, topicId);
		if (completion)
			completion(tags);
	}];
}

- (void)searchSavedMessagesWithQuery:(NSString *)query
							tagEmoji:(NSString *)tagEmoji
					tagCustomEmojiId:(int64_t)tagCustomEmojiId
							 topicId:(int64_t)topicId
					   fromMessageId:(int64_t)fromMessageId
							   limit:(NSInteger)limit
						  completion:(void (^)(NSArray<TDMessage *> *messages, int64_t nextFromMessageId))completion {
	TDReactionType *tag = nil;
	if (tagCustomEmojiId)
		tag = TGSavedCustomEmojiReactionType(tagCustomEmojiId);
	else if (tagEmoji.length)
		tag = TGSavedReactionType(tagEmoji);
	[self tdSearchSavedMessagesWithSavedMessagesTopicId:topicId
													tag:tag
												  query:query ?: @""
										  fromMessageId:fromMessageId
												 offset:0
												  limit:(int32_t)limit
											 completion:^(TDFoundChatMessages *result, TDError *error) {
												 if (!completion)
													 return;
												 if (error) {
													 completion(@[], 0);
													 return;
												 }
												 completion(result.messages, result.nextFromMessageId);
											 }];
}

#pragma mark - account switch

- (void)resetSavedMessagesCachesForAccountSwitch {
	[self resetSavedMessagesTopicsCache];
	[TGSavedTagLabels() removeAllObjects];
	[TGSavedTitleLookups() removeAllObjects];
}

@end
