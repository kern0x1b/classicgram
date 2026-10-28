#import "TGClient+ChatManagement.h"
#import "TGClient+ChatState.h"
#import "TGClient+Search.h"
#import "TGClient+Private.h"
#import "TGClient+TypedAnswer.h"
#import "TGLocalization.h"
#import "TGFlattenSearch.h"
#import "TGMessageTopic.h"
#import "TDChatType.h"
#import "TDChat.h"
#import "TDChatTypeSupergroup.h"
#import "TDChats.h"
#import "TDClearSearchedForTags.h"
#import "TDError.h"
#import "TDGetChat.h"
#import "TDGetSearchedForTags.h"
#import "TDGetSupergroup.h"
#import "TDHashtags.h"
#import "TDGetChatMessageByDate.h"
#import "TDGetChatMessageCalendar.h"
#import "TDGetChatSparseMessagePositions.h"
#import "TDMessage.h"
#import "TDMessageCalendar.h"
#import "TDMessagePositions.h"
#import "TDMessageSender.h"
#import "TDSearchMessagesFilter.h"
#import "TDSearchMessagesFilterAnimation.h"
#import "TDSearchMessagesFilterAudio.h"
#import "TDSearchMessagesFilterDocument.h"
#import "TDSearchMessagesFilterEmpty.h"
#import "TDSearchMessagesFilterPhotoAndVideo.h"
#import "TDSearchMessagesFilterPinned.h"
#import "TDSearchMessagesFilterUnreadMention.h"
#import "TDSearchMessagesFilterUnreadReaction.h"
#import "TDSearchMessagesFilterUrl.h"
#import "TDSearchMessagesFilterVoiceAndVideoNote.h"
#import "TDSearchMessagesFilterVoiceNote.h"
#import "TDRemoveSearchedForTag.h"
#import "TDSearchChatAffiliateProgram.h"
#import "TDSearchChatTypeFilter.h"
#import "TDSearchChatTypeFilterBot.h"
#import "TDSearchChatTypeFilterChannel.h"
#import "TDSearchChatsOnServer.h"
#import "TDSearchHashtags.h"
#import "TDSearchPublicChat.h"
#import "TDSearchPublicChats.h"
#import "TDSearchRecentlyFoundChats.h"
#import "TDSupergroup.h"
#import "TGChatSummary.h"

static const int32_t TGSearchFailureCode = 500;

static TDError *TGSearchFailure(NSString *reason) {
	NSString *message = [@"search " stringByAppendingString:reason];
	return [[TDError alloc] initWithCode:TGSearchFailureCode message:message];
}

static BOOL TGSearchChatIsForum(TGClient *client, int64_t chatId) {
	id value = client.chatsById[@(chatId)][@"isForum"];
	return [value isKindOfClass:NSNumber.class] && [value boolValue];
}

static TDSearchMessagesFilter *TGSearchFilterNamed(NSString *name) {
	NSDictionary *classes = @{
		@"searchMessagesFilterEmpty" : TDSearchMessagesFilterEmpty.class,
		@"searchMessagesFilterPhotoAndVideo" : TDSearchMessagesFilterPhotoAndVideo.class,
		@"searchMessagesFilterAudio" : TDSearchMessagesFilterAudio.class,
		@"searchMessagesFilterDocument" : TDSearchMessagesFilterDocument.class,
		@"searchMessagesFilterUrl" : TDSearchMessagesFilterUrl.class,
		@"searchMessagesFilterVoiceAndVideoNote" : TDSearchMessagesFilterVoiceAndVideoNote.class,
		@"searchMessagesFilterVoiceNote" : TDSearchMessagesFilterVoiceNote.class,
		@"searchMessagesFilterUnreadReaction" : TDSearchMessagesFilterUnreadReaction.class,
		@"searchMessagesFilterUnreadMention" : TDSearchMessagesFilterUnreadMention.class,
		@"searchMessagesFilterPinned" : TDSearchMessagesFilterPinned.class,
		@"searchMessagesFilterAnimation" : TDSearchMessagesFilterAnimation.class,
	};
	Class filterClass = classes[name];
	return filterClass ? [[filterClass alloc] init] : nil;
}

@implementation TGClient (Search)

#pragma mark - shaping

- (NSString *)tgs_titleForChat:(int64_t)chatId {
	NSArray *lists = [NSArray arrayWithObjects:
			self.chats ?: [NSArray array], self.archivedChats ?: [NSArray array], nil];
	for (NSArray *list in lists) {
		if (![list isKindOfClass:NSArray.class])
			continue;
		for (NSDictionary *c in list) {
			if (![c isKindOfClass:NSDictionary.class])
				continue;
			if ([c[@"id"] longLongValue] == chatId) {
				NSString *title = c[@"title"];
				return [title isKindOfClass:NSString.class] ? title : nil;
			}
		}
	}
	NSString *cachedTitle = self.chatsById[@(chatId)][@"title"];
	return [cachedTitle isKindOfClass:NSString.class] ? cachedTitle : nil;
}

- (NSDictionary *)tgs_rowForMessage:(NSDictionary *)m {
	if (![m isKindOfClass:NSDictionary.class])
		return nil;
	NSDictionary *content = m[@"content"];
	int64_t chatId = [m[@"chat_id"] longLongValue];

	int64_t senderId = 0;
	NSString *senderName = nil;
	NSDictionary *sender = m[@"sender_id"];
	if ([sender isKindOfClass:NSDictionary.class] &&
		TDMessageSenderKindForTypeName(sender[@"@type"]) == TDMessageSenderKindMessageSenderUser) {
		senderId = [sender[@"user_id"] longLongValue];
		senderName = senderId ? [self nameForUserId:senderId] : nil;
	} else if ([sender isKindOfClass:NSDictionary.class] &&
		TDMessageSenderKindForTypeName(sender[@"@type"]) == TDMessageSenderKindMessageSenderChat) {
		int64_t senderChatId = [sender[@"chat_id"] longLongValue];
		if (senderChatId && senderChatId != chatId)
			senderName = [self tgs_titleForChat:senderChatId];
	}
	NSNumber *photoId = TGSearchPhotoIdForContent(content);
	NSString *kind = [content isKindOfClass:NSDictionary.class] ? content[@"@type"] : nil;

	return [NSDictionary dictionaryWithObjectsAndKeys:
			m[@"id"] ?: [NSNumber numberWithInt:0], @"id",
		[NSNumber numberWithLongLong:chatId], @"chatId",
		[self tgs_titleForChat:chatId] ?: @"", @"chatTitle",
		TGSearchTextForContent(content), @"text",
		m[@"date"] ?: [NSNumber numberWithInt:0], @"date",
		m[@"is_outgoing"] ?: [NSNumber numberWithBool:NO], @"outgoing",
		[NSNumber numberWithLongLong:senderId], @"senderId",
		senderName ?: @"", @"senderName",
		photoId ?: [NSNull null], @"photoId",
		[kind isKindOfClass:NSString.class] ? kind : @"", @"kind",
		nil];
}

- (NSArray *)tgs_rowsForMessages:(id)messages {
	NSMutableArray *out = [NSMutableArray array];
	if (![messages isKindOfClass:NSArray.class])
		return out;
	for (NSDictionary *m in messages) {
		NSDictionary *row = [self tgs_rowForMessage:m];
		if (row)
			[out addObject:row];
	}
	return out;
}

- (NSDictionary *)tgs_filterObject:(NSString *)filter {
	if (![filter isKindOfClass:NSString.class] || !filter.length)
		return [NSDictionary dictionaryWithObject:@"searchMessagesFilterEmpty" forKey:@"@type"];
	return [NSDictionary dictionaryWithObject:filter forKey:@"@type"];
}

- (NSString *)tgs_string:(id)value {
	return [value isKindOfClass:NSString.class] ? value : @"";
}

- (void)tgs_foundMessages:(NSDictionary *)request
			   completion:(void (^)(NSArray *, NSString *))completion {
	[self request:request completion:^(NSDictionary *result) {
		if (!completion)
			return;
		if (![result isKindOfClass:NSDictionary.class] ||
			[result[@"@type"] isEqualToString:@"error"]) {
			completion([NSArray array], @"");
			return;
		}
		NSString *next = result[@"next_offset"];
		completion([self tgs_rowsForMessages:result[@"messages"]],
			[next isKindOfClass:NSString.class] ? next : @"");
	}];
}

- (void)tgs_foundChatMessages:(NSDictionary *)request
				   completion:(void (^)(NSArray *, int64_t, NSInteger))completion {
	[self request:request completion:^(NSDictionary *result) {
		if (!completion)
			return;
		if (![result isKindOfClass:NSDictionary.class] ||
			[result[@"@type"] isEqualToString:@"error"]) {
			completion([NSArray array], 0, 0);
			return;
		}
		completion([self tgs_rowsForMessages:result[@"messages"]],
			[result[@"next_from_message_id"] longLongValue],
			[result[@"total_count"] integerValue]);
	}];
}

- (void)tgs_hashtags:(TDFunction *)function completion:(void (^)(NSArray<NSString *> *, TDError *))completion {
	[self sendFunction:function typedCompletion:^(TDHashtags *result, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(nil, error);
			return;
		}
		completion(result.hashtags, nil);
	}];
}

#pragma mark - global message search

- (void)searchMessagesWithQuery:(NSString *)query
						 filter:(NSString *)filter
					   chatType:(NSString *)chatType
						minDate:(NSInteger)minDate
						maxDate:(NSInteger)maxDate
					archiveOnly:(BOOL)archiveOnly
						 offset:(NSString *)offset
						  limit:(NSInteger)limit
					 completion:(void (^)(NSArray *, NSString *))completion {
	NSMutableDictionary *request = [NSMutableDictionary dictionary];
	[request setObject:@"searchMessages" forKey:@"@type"];
	[request setObject:[self tgs_string:query] forKey:@"query"];
	[request setObject:[self tgs_string:offset] forKey:@"offset"];
	[request setObject:[NSNumber numberWithInteger:limit > 0 ? limit : 50] forKey:@"limit"];
	[request setObject:[self tgs_filterObject:filter] forKey:@"filter"];
	[request setObject:[NSNumber numberWithInteger:minDate > 0 ? minDate : 0] forKey:@"min_date"];
	[request setObject:[NSNumber numberWithInteger:maxDate > 0 ? maxDate : 0] forKey:@"max_date"];
	if (archiveOnly)
		[request setObject:[NSDictionary dictionaryWithObject:@"chatListArchive" forKey:@"@type"]
					forKey:@"chat_list"];

	if ([chatType isKindOfClass:NSString.class] && chatType.length) {
		NSString *type = nil;
		if ([chatType isEqualToString:@"private"])
			type = @"searchMessagesChatTypeFilterPrivate";
		else if ([chatType isEqualToString:@"group"])
			type = @"searchMessagesChatTypeFilterGroup";
		else if ([chatType isEqualToString:@"channel"])
			type = @"searchMessagesChatTypeFilterChannel";
		if (type)
			[request setObject:[NSDictionary dictionaryWithObject:type forKey:@"@type"]
						forKey:@"chat_type_filter"];
	}

	[self tgs_foundMessages:request completion:completion];
}

- (void)searchMessagesWithQuery:(NSString *)query
						 filter:(NSString *)filter
						 offset:(NSString *)offset
					 completion:(void (^)(NSArray *, NSString *))completion {
	[self searchMessagesWithQuery:query
						   filter:filter
						 chatType:nil
						  minDate:0
						  maxDate:0
					  archiveOnly:NO
						   offset:offset
							limit:50
					   completion:completion];
}

#pragma mark - in-chat message search

- (void)searchMessagesInChat:(int64_t)chatId
					   query:(NSString *)query
				senderUserId:(int64_t)senderUserId
					  filter:(NSString *)filter
			   fromMessageId:(int64_t)fromMessageId
					   limit:(NSInteger)limit
				  completion:(void (^)(NSArray *, int64_t, NSInteger))completion {
	[self searchMessagesInChat:chatId
						  query:query
				   senderUserId:senderUserId
						 filter:filter
					   threadId:0
			directMessagesTopic:0
					 savedTopic:0
				  fromMessageId:fromMessageId
						  limit:limit
					 completion:completion];
}

- (void)searchMessagesInChat:(int64_t)chatId
					   query:(NSString *)query
				senderUserId:(int64_t)senderUserId
					  filter:(NSString *)filter
					threadId:(int64_t)threadId
		 directMessagesTopic:(int64_t)directMessagesTopicId
				  savedTopic:(int64_t)savedTopicId
			   fromMessageId:(int64_t)fromMessageId
					   limit:(NSInteger)limit
				  completion:(void (^)(NSArray *, int64_t, NSInteger))completion {
	NSMutableDictionary *request = [NSMutableDictionary dictionary];
	[request setObject:@"searchChatMessages" forKey:@"@type"];
	[request setObject:[NSNumber numberWithLongLong:chatId] forKey:@"chat_id"];
	[request setObject:[self tgs_string:query] forKey:@"query"];
	[request setObject:[NSNumber numberWithLongLong:fromMessageId] forKey:@"from_message_id"];
	[request setObject:[NSNumber numberWithInt:0] forKey:@"offset"];
	[request setObject:[NSNumber numberWithInteger:limit > 0 ? limit : 50] forKey:@"limit"];
	[request setObject:[self tgs_filterObject:filter] forKey:@"filter"];

	if (senderUserId != 0) {
		[request setObject:[NSDictionary dictionaryWithObjectsAndKeys:
								   @"messageSenderUser", @"@type",
							   [NSNumber numberWithLongLong:senderUserId], @"user_id", nil]
					forKey:@"sender_id"];
	}

	NSDictionary *topic = TGTopicDictionary(threadId, directMessagesTopicId, savedTopicId,
		TGSearchChatIsForum(self, chatId));
	if (topic)
		[request setObject:topic forKey:@"topic_id"];

	[self tgs_foundChatMessages:request completion:completion];
}

- (void)searchSecretMessagesInChat:(int64_t)chatId
							  query:(NSString *)query
							 filter:(NSString *)filter
							 offset:(NSString *)offset
							  limit:(NSInteger)limit
						 completion:(void (^)(NSArray *, NSString *, NSInteger))completion {
	NSMutableDictionary *request = [NSMutableDictionary dictionary];
	[request setObject:@"searchSecretMessages" forKey:@"@type"];
	[request setObject:[NSNumber numberWithLongLong:chatId] forKey:@"chat_id"];
	[request setObject:[self tgs_string:query] forKey:@"query"];
	[request setObject:[self tgs_string:offset] forKey:@"offset"];
	[request setObject:[NSNumber numberWithInteger:limit > 0 ? limit : 50] forKey:@"limit"];
	[request setObject:[self tgs_filterObject:filter] forKey:@"filter"];

	[self request:request completion:^(NSDictionary *result) {
		if (!completion)
			return;
		if (![result isKindOfClass:NSDictionary.class] ||
			[result[@"@type"] isEqualToString:@"error"]) {
			completion([NSArray array], @"", 0);
			return;
		}
		NSString *next = result[@"next_offset"];
		completion([self tgs_rowsForMessages:result[@"messages"]],
			[next isKindOfClass:NSString.class] ? next : @"",
			[result[@"total_count"] integerValue]);
	}];
}

- (void)recentLocationMessagesInChat:(int64_t)chatId
							   limit:(NSInteger)limit
						  completion:(void (^)(NSArray *))completion {
	[self request:[NSDictionary dictionaryWithObjectsAndKeys:
						  @"searchChatRecentLocationMessages", @"@type",
					  [NSNumber numberWithLongLong:chatId], @"chat_id",
					  [NSNumber numberWithInteger:limit > 0 ? limit : 20], @"limit", nil]
		completion:^(NSDictionary *result) {
			if (!completion)
				return;
			completion([self tgs_rowsForMessages:
					[result isKindOfClass:NSDictionary.class] ? result[@"messages"] : nil]);
		}];
}

#pragma mark - special message searches

- (void)searchPublicMessagesWithTag:(NSString *)tag
							 offset:(NSString *)offset
							  limit:(NSInteger)limit
						 completion:(void (^)(NSArray *, NSString *))completion {
	[self tgs_foundMessages:[NSDictionary dictionaryWithObjectsAndKeys:
									@"searchPublicMessagesByTag", @"@type",
								[self tgs_string:tag], @"tag",
								[self tgs_string:offset], @"offset",
								[NSNumber numberWithInteger:limit > 0 ? limit : 50], @"limit", nil]
				 completion:completion];
}

#pragma mark - global public-post search

- (NSDictionary *)tgs_publicPostSearchLimitsFromResult:(NSDictionary *)limits {
	if (![limits isKindOfClass:NSDictionary.class])
		return nil;
	return @{
		@"dailyFreeQueryCount" : [limits[@"daily_free_query_count"] isKindOfClass:NSNumber.class]
			? limits[@"daily_free_query_count"]
			: @0,
		@"remainingFreeQueryCount" : [limits[@"remaining_free_query_count"] isKindOfClass:NSNumber.class]
			? limits[@"remaining_free_query_count"]
			: @0,
		@"nextFreeQueryIn" : [limits[@"next_free_query_in"] isKindOfClass:NSNumber.class]
			? limits[@"next_free_query_in"]
			: @0,
		@"starCount" : [limits[@"star_count"] isKindOfClass:NSNumber.class]
			? limits[@"star_count"]
			: @0,
		@"isCurrentQueryFree" : @([limits[@"is_current_query_free"] boolValue]),
	};
}

- (void)publicPostSearchLimitsForQuery:(NSString *)query
							completion:(void (^)(NSDictionary *limits))completion {
	[self request:[NSDictionary dictionaryWithObjectsAndKeys:
						  @"getPublicPostSearchLimits", @"@type",
					  [self tgs_string:query], @"query", nil]
		completion:^(NSDictionary *result) {
			if (!completion)
				return;
			if (![result isKindOfClass:NSDictionary.class] ||
				[result[@"@type"] isEqualToString:@"error"]) {
				completion(nil);
				return;
			}
			completion([self tgs_publicPostSearchLimitsFromResult:result]);
		}];
}

- (void)searchPublicPostsWithQuery:(NSString *)query
							offset:(NSString *)offset
						 starCount:(NSInteger)starCount
							 limit:(NSInteger)limit
						completion:(void (^)(NSArray *, NSString *, NSDictionary *, BOOL, NSString *))completion {
	[self request:[NSDictionary dictionaryWithObjectsAndKeys:
						  @"searchPublicPosts", @"@type",
					  [self tgs_string:query], @"query",
					  [self tgs_string:offset], @"offset",
					  [NSNumber numberWithInteger:limit > 0 ? limit : 20], @"limit",
					  [NSNumber numberWithInteger:starCount > 0 ? starCount : 0], @"star_count", nil]
		completion:^(NSDictionary *result) {
			if (!completion)
				return;
			if (![result isKindOfClass:NSDictionary.class] ||
				[result[@"@type"] isEqualToString:@"error"]) {
				NSString *message = [result isKindOfClass:NSDictionary.class]
					? result[@"message"]
					: nil;
				completion([NSArray array], @"", nil, NO,
					[message isKindOfClass:NSString.class] && message.length ? message : nil);
				return;
			}
			NSString *next = result[@"next_offset"];
			completion([self tgs_rowsForMessages:result[@"messages"]],
				[next isKindOfClass:NSString.class] ? next : @"",
				[self tgs_publicPostSearchLimitsFromResult:result[@"search_limits"]],
				[result[@"are_limits_exceeded"] boolValue],
				nil);
		}];
}

#pragma mark - hashtags

- (void)searchHashtagsWithPrefix:(NSString *)prefix
						   limit:(NSInteger)limit
					  completion:(void (^)(NSArray<NSString *> *, TDError *))completion {
	[self tgs_hashtags:[[TDSearchHashtags alloc] initWithPrefix:prefix limit:(int32_t)limit]
			completion:completion];
}

- (void)searchedForTagsWithPrefix:(NSString *)prefix
							limit:(NSInteger)limit
					   completion:(void (^)(NSArray<NSString *> *, TDError *))completion {
	[self tgs_hashtags:[[TDGetSearchedForTags alloc] initWithTagPrefix:prefix limit:(int32_t)limit]
			completion:completion];
}

- (void)removeSearchedForTag:(NSString *)tag {
	if (!tag.length)
		return;
	[self sendFunction:[[TDRemoveSearchedForTag alloc] initWithTag:tag] typedCompletion:nil];
}

- (void)clearSearchedForTagsIncludingCashtags:(BOOL)cashtags {
	[self sendFunction:[[TDClearSearchedForTags alloc] initWithClearCashtags:cashtags] typedCompletion:nil];
}

#pragma mark - public chats

- (void)tgs_summaryForChat:(TDChat *)chat completion:(void (^)(TGChatSummary *, TDError *))completion {
	int64_t savedId = [self savedMessagesChatId];
	NSString *savedTitle = TGSavedMessagesTitle();
	TDChatType *type = chat.type;
	if (type.kind != TDChatTypeKindChatTypeSupergroup) {
		completion([TGChatSummary summaryForChat:chat supergroup:nil savedChatId:savedId savedTitle:savedTitle], nil);
		return;
	}
	[self sendFunction:[[TDGetSupergroup alloc] initWithSupergroupId:((TDChatTypeSupergroup *)type).supergroupId]
		typedCompletion:^(TDSupergroup *supergroup, TDError *error) {
			if (error) {
				completion(nil, error);
				return;
			}
			completion([TGChatSummary summaryForChat:chat supergroup:supergroup savedChatId:savedId savedTitle:savedTitle], nil);
		}];
}

- (void)tgs_summariesForChatIds:(NSArray<NSNumber *> *)chatIds
					 completion:(void (^)(NSArray<TGChatSummary *> *, TDError *))completion {
	if (!chatIds.count) {
		completion(@[], nil);
		return;
	}
	NSMutableArray *summaries = [NSMutableArray array];
	for (NSUInteger i = 0; i < chatIds.count; i++)
		[summaries addObject:[NSNull null]];

	__block NSUInteger pending = chatIds.count;
	__block BOOL failed = NO;
	for (NSUInteger i = 0; i < chatIds.count; i++) {
		NSUInteger slot = i;
		[self chatSummaryForChatId:[chatIds[i] longLongValue]
						completion:^(TGChatSummary *summary, TDError *error) {
							if (failed)
								return;
							if (error) {
								failed = YES;
								completion(nil, error);
								return;
							}
							[summaries replaceObjectAtIndex:slot withObject:summary];
							pending--;
							if (pending == 0)
								completion(summaries, nil);
						}];
	}
}

- (void)chatSummaryForChatId:(int64_t)chatId
				  completion:(void (^)(TGChatSummary *, TDError *))completion {
	[self sendFunction:[[TDGetChat alloc] initWithChatId:chatId]
		typedCompletion:^(TDChat *chat, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			[self tgs_summaryForChat:chat completion:completion];
		}];
}

- (void)publicChatWithUsername:(NSString *)username
					completion:(void (^)(TGChatSummary *, TDError *))completion {
	NSString *name = username;
	while ([name hasPrefix:@"@"])
		name = [name substringFromIndex:1];
	if (!name.length) {
		if (completion)
			completion(nil, TGSearchFailure(@"has no username to look up"));
		return;
	}
	[self sendFunction:[[TDSearchPublicChat alloc] initWithUsername:name]
		typedCompletion:^(TDChat *chat, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			[self tgs_summaryForChat:chat completion:completion];
		}];
}

- (void)chatAffiliateProgramWithUsername:(NSString *)username
								referrer:(NSString *)referrer
							  completion:(void (^)(TGChatSummary *, TDError *))completion {
	NSString *name = username;
	while ([name hasPrefix:@"@"])
		name = [name substringFromIndex:1];
	if (!name.length) {
		if (completion)
			completion(nil, TGSearchFailure(@"has no username to look up"));
		return;
	}
	[self sendFunction:[[TDSearchChatAffiliateProgram alloc] initWithUsername:name referrer:referrer]
		typedCompletion:^(TDChat *chat, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			[self tgs_summaryForChat:chat completion:completion];
		}];
}

- (void)searchPublicChatsWithQuery:(NSString *)query
							  type:(NSString *)type
						completion:(void (^)(NSArray<TGChatSummary *> *, TDError *))completion {
	TDSearchChatTypeFilter *filter = nil;
	if ([type isEqualToString:@"channel"])
		filter = [[TDSearchChatTypeFilterChannel alloc] init];
	else if ([type isEqualToString:@"bot"])
		filter = [[TDSearchChatTypeFilterBot alloc] init];
	[self sendFunction:[[TDSearchPublicChats alloc] initWithQuery:query typeFilter:filter]
		typedCompletion:^(TDChats *chats, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			[self tgs_summariesForChatIds:chats.chatIds completion:completion];
		}];
}

- (void)searchChatsOnServerWithQuery:(NSString *)query
							   limit:(NSInteger)limit
						  completion:(void (^)(NSArray<TGChatSummary *> *, TDError *))completion {
	[self sendFunction:[[TDSearchChatsOnServer alloc] initWithQuery:query typeFilter:nil limit:(int32_t)limit]
		typedCompletion:^(TDChats *chats, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			[self tgs_summariesForChatIds:chats.chatIds completion:completion];
		}];
}

#pragma mark - recents

- (void)recentlyFoundChatsWithQuery:(NSString *)query
							  limit:(NSInteger)limit
						 completion:(void (^)(NSArray<TGChatSummary *> *, TDError *))completion {
	[self sendFunction:[[TDSearchRecentlyFoundChats alloc] initWithQuery:query typeFilter:nil limit:(int32_t)limit]
		typedCompletion:^(TDChats *chats, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			[self tgs_summariesForChatIds:chats.chatIds completion:completion];
		}];
}

#pragma mark - jumping around a history

- (void)messageInChat:(int64_t)chatId
		closestToDate:(NSInteger)date
		   completion:(void (^)(int64_t, TDError *))completion {
	[self sendFunction:[[TDGetChatMessageByDate alloc] initWithChatId:chatId date:(int32_t)date]
		typedCompletion:^(TDMessage *message, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(0, error);
				return;
			}
			completion(message.identifier, nil);
		}];
}

- (void)messageCalendarForChat:(int64_t)chatId
						filter:(NSString *)filter
				 fromMessageId:(int64_t)fromMessageId
					completion:(void (^)(TDMessageCalendar *, TDError *))completion {
	TDSearchMessagesFilter *searchFilter = TGSearchFilterNamed(filter);
	if (!searchFilter) {
		if (completion)
			completion(nil, TGSearchFailure(@"has an unknown filter"));
		return;
	}
	[self sendFunction:[[TDGetChatMessageCalendar alloc] initWithChatId:chatId topicId:nil filter:searchFilter fromMessageId:fromMessageId]
		typedCompletion:^(TDMessageCalendar *calendar, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(calendar, nil);
		}];
}

- (void)sparseMessagePositionsInChat:(int64_t)chatId
							  filter:(NSString *)filter
					   fromMessageId:(int64_t)fromMessageId
							   limit:(NSInteger)limit
						  completion:(void (^)(TDMessagePositions *, TDError *))completion {
	TDSearchMessagesFilter *searchFilter = TGSearchFilterNamed(filter);
	if (!searchFilter) {
		if (completion)
			completion(nil, TGSearchFailure(@"has an unknown filter"));
		return;
	}
	[self sendFunction:[[TDGetChatSparseMessagePositions alloc] initWithChatId:chatId filter:searchFilter
																	fromMessageId:fromMessageId limit:(int32_t)limit
															 savedMessagesTopicId:0]
		typedCompletion:^(TDMessagePositions *positions, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(positions, nil);
		}];
}

#pragma mark - text helpers

- (void)indexesOfStrings:(NSArray *)strings
		  matchingPrefix:(NSString *)query
				   limit:(NSInteger)limit
			  completion:(void (^)(NSArray *))completion {
	NSMutableArray *safe = [NSMutableArray array];
	if ([strings isKindOfClass:NSArray.class])
		for (id s in strings)
			[safe addObject:[s isKindOfClass:NSString.class] ? s : @""];

	[self request:[NSDictionary dictionaryWithObjectsAndKeys:
						  @"searchStringsByPrefix", @"@type",
					  safe, @"strings",
					  [self tgs_string:query], @"query",
					  [NSNumber numberWithInteger:limit > 0 ? limit : (NSInteger)safe.count], @"limit",
					  [NSNumber numberWithBool:NO], @"return_none_for_empty_query", nil]
		completion:^(NSDictionary *result) {
			if (!completion)
				return;
			NSArray *positions = [result isKindOfClass:NSDictionary.class]
				? result[@"positions"]
				: nil;
			if (![positions isKindOfClass:NSArray.class]) {
				completion([NSArray array]);
				return;
			}
			NSMutableArray *out = [NSMutableArray array];
			for (id p in positions)
				if ([p isKindOfClass:NSNumber.class])
					[out addObject:p];
			completion(out);
		}];
}

- (void)positionOfQuote:(NSString *)quote
				 inText:(NSString *)text
			 completion:(void (^)(NSInteger))completion {
	NSDictionary *textObject = [NSDictionary dictionaryWithObjectsAndKeys:
			@"formattedText", @"@type",
		[self tgs_string:text], @"text",
		[NSArray array], @"entities", nil];
	NSDictionary *quoteObject = [NSDictionary dictionaryWithObjectsAndKeys:
			@"formattedText", @"@type",
		[self tgs_string:quote], @"text",
		[NSArray array], @"entities", nil];

	[self request:[NSDictionary dictionaryWithObjectsAndKeys:
						  @"searchQuote", @"@type",
					  textObject, @"text",
					  quoteObject, @"quote",
					  [NSNumber numberWithInt:0], @"quote_position", nil]
		completion:^(NSDictionary *result) {
			if (!completion)
				return;
			if (![result isKindOfClass:NSDictionary.class] ||
				![result[@"@type"] isEqualToString:@"foundPosition"]) {
				completion(-1);
				return;
			}
			completion([result[@"position"] integerValue]);
		}];
}

- (void)sharedMediaInChat:(int64_t)chatId
				  topicId:(int64_t)topicId
					query:(NSString *)query
			   filterName:(NSString *)filterName
			fromMessageId:(int64_t)fromMessageId
					limit:(NSInteger)limit
			   completion:(void (^)(NSDictionary *page, int64_t nextFromMessageId))completion {
	NSMutableDictionary *request = [@{
		@"@type" : @"searchChatMessages",
		@"chat_id" : @(chatId),
		@"query" : query ?: @"",
		@"from_message_id" : @(fromMessageId),
		@"offset" : @(0),
		@"limit" : @(limit),
		@"filter" : @{@"@type" : filterName ?: @"searchMessagesFilterEmpty"},
	} mutableCopy];
	NSDictionary *topic = TGTopicDictionary(topicId, 0, 0, TGSearchChatIsForum(self, chatId));
	if (topic)
		request[@"topic_id"] = topic;

	[self request:request completion:^(NSDictionary *result) {
		if (!completion)
			return;
		if (TGResultIsError(result)) {
			completion(nil, 0);
			return;
		}
		completion(result, [result[@"next_from_message_id"] longLongValue]);
	}];
}

- (void)rawMessageWithId:(int64_t)messageId
				  inChat:(int64_t)chatId
			  completion:(void (^)(NSDictionary *rawMessage))completion {
	[self request:@{@"@type" : @"getMessage",
		@"chat_id" : @(chatId),
		@"message_id" : @(messageId)}
		completion:^(NSDictionary *result) {
			if (completion)
				completion(TGResultIsError(result) ? nil : result);
		}];
}

@end
