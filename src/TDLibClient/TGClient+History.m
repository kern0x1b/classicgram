#import "TDLib.h"
#import "TGClient+ChatStore.h"
#import "TGClient+Private.h"
#import "TGClient+TypedAnswer.h"
#import "TDLib.h"
#import "TGLocalization.h"
#import "TGFlattenMessage.h"
#import "TGHistoryDerivation.h"
#import "TGMessageTopic.h"
#import "AppDelegate.h"

static BOOL TGHistoryChatIsForum(TGClient *client, int64_t chatId) {
	return [client isForumChat:[client chatForId:chatId]];
}

static NSArray *TGHistoryFlattened(NSArray<TDMessage *> *messages) {
	NSMutableArray *out = [NSMutableArray arrayWithCapacity:messages.count];
	for (TDMessage *message in messages) {
		NSDictionary *flat = TGFlattenMessage(message.rawJSON, TGCurrentFlattenContext());
		if (flat)
			[out addObject:flat];
	}
	return out;
}

static void TGHistoryReply(TDMessages *answer, TDError *error, NSString *source,
	void (^completion)(NSArray *)) {
	if (!answer) {
		NSLog(@"TGClient: %@ -> %@", source, error.message);
		if (completion)
			completion(nil);
		return;
	}
	if (completion)
		completion(TGHistoryFlattened(TGHistoryOldestFirst(answer.messages, 0)));
}

@implementation TGClient (History)

- (void)historyForChat:(int64_t)chatId
				thread:(int64_t)threadId
				 limit:(NSInteger)limit
			 onlyLocal:(BOOL)onlyLocal
			completion:(void (^)(NSArray *))completion {
	[self historyForChat:chatId thread:threadId limit:limit onlyLocal:onlyLocal
				progress:nil
			  completion:completion];
}

- (void)historyForChat:(int64_t)chatId
				thread:(int64_t)threadId
				 limit:(NSInteger)limit
			 onlyLocal:(BOOL)onlyLocal
			  progress:(void (^)(NSArray *))progress
			completion:(void (^)(NSArray *))completion {
	if (threadId == 0) {
		[self historyForChat:chatId limit:limit onlyLocal:onlyLocal
					progress:progress
				  completion:completion];
		return;
	}
	if (onlyLocal) {
		if (completion)
			completion(@[]);
		return;
	}
	[self historyForChat:chatId thread:threadId limit:limit completion:completion];
}

- (TDFunction *)historyRequestForChat:(int64_t)chatId
							   thread:(int64_t)threadId
								 from:(int64_t)fromMessageId
							   offset:(NSInteger)offset
								limit:(NSInteger)limit
							onlyLocal:(BOOL)onlyLocal {
	if (threadId != 0)
		return [[TDGetMessageThreadHistory alloc] initWithChatId:chatId messageId:threadId
												   fromMessageId:fromMessageId
														  offset:(int32_t)offset
														   limit:(int32_t)limit];
	return [[TDGetChatHistory alloc] initWithChatId:chatId fromMessageId:fromMessageId
											 offset:(int32_t)offset
											  limit:(int32_t)limit
										  onlyLocal:onlyLocal];
}

- (void)historyForChat:(int64_t)chatId
				thread:(int64_t)threadId
				 limit:(NSInteger)limit
			completion:(void (^)(NSArray *))completion {
	if (threadId == 0) {
		[self historyForChat:chatId limit:limit completion:completion];
		return;
	}

	[self sendFunction:[[TDGetMessageThreadHistory alloc] initWithChatId:chatId messageId:threadId
														   fromMessageId:0
																  offset:0
																   limit:(int32_t)limit]
		typedCompletion:^(TDMessages *answer, TDError *error) {
			TGHistoryReply(answer, error, @"thread history", completion);
		}];
}

- (void)historyForSavedTopic:(int64_t)savedTopicId
					   limit:(NSInteger)limit
				  completion:(void (^)(NSArray *))completion {
	if (savedTopicId == 0) {
		if (completion)
			completion(@[]);
		return;
	}

	[self sendFunction:[[TDGetSavedMessagesTopicHistory alloc] initWithSavedMessagesTopicId:savedTopicId
																			  fromMessageId:0
																					 offset:0
																					  limit:(int32_t)(limit > 0 ? limit : 50)]
		typedCompletion:^(TDMessages *answer, TDError *error) {
			TGHistoryReply(answer, error, @"getSavedMessagesTopicHistory", completion);
		}];
}

- (void)historyForDirectMessagesTopic:(int64_t)topicId
							   inChat:(int64_t)chatId
								limit:(NSInteger)limit
						   completion:(void (^)(NSArray *))completion {
	if (topicId == 0 || chatId == 0) {
		if (completion)
			completion(@[]);
		return;
	}

	[self sendFunction:[[TDGetDirectMessagesChatTopicHistory alloc] initWithChatId:chatId topicId:topicId
																	 fromMessageId:0
																			offset:0
																			 limit:(int32_t)(limit > 0 ? limit : 50)]
		typedCompletion:^(TDMessages *answer, TDError *error) {
			TGHistoryReply(answer, error, @"getDirectMessagesChatTopicHistory", completion);
		}];
}

- (void)historyForSavedTopic:(int64_t)savedTopicId
			   aroundMessage:(int64_t)anchorMessageId
					   newer:(NSInteger)newerWanted
					   limit:(NSInteger)limit
				  completion:(void (^)(NSArray *))completion {
	if (anchorMessageId == 0 || savedTopicId == 0) {
		[self historyForSavedTopic:savedTopicId limit:limit completion:completion];
		return;
	}
	NSInteger newer = MIN(MAX(newerWanted, 0), MAX(limit - 1, 0));
	[self sendFunction:[[TDGetSavedMessagesTopicHistory alloc] initWithSavedMessagesTopicId:savedTopicId
																			  fromMessageId:anchorMessageId
																					 offset:-(int32_t)newer
																					  limit:(int32_t)limit]
		typedCompletion:^(TDMessages *answer, TDError *error) {
			TGHistoryReply(answer, error, @"getSavedMessagesTopicHistory", completion);
		}];
}

- (void)historyForDirectMessagesTopic:(int64_t)topicId
							   inChat:(int64_t)chatId
						aroundMessage:(int64_t)anchorMessageId
								newer:(NSInteger)newerWanted
								limit:(NSInteger)limit
						   completion:(void (^)(NSArray *))completion {
	if (anchorMessageId == 0 || topicId == 0 || chatId == 0) {
		[self historyForDirectMessagesTopic:topicId inChat:chatId limit:limit completion:completion];
		return;
	}
	NSInteger newer = MIN(MAX(newerWanted, 0), MAX(limit - 1, 0));
	[self sendFunction:[[TDGetDirectMessagesChatTopicHistory alloc] initWithChatId:chatId
																		   topicId:topicId
																	 fromMessageId:anchorMessageId
																			offset:-(int32_t)newer
																			 limit:(int32_t)limit]
		typedCompletion:^(TDMessages *answer, TDError *error) {
			TGHistoryReply(answer, error, @"getDirectMessagesChatTopicHistory", completion);
		}];
}

- (void)searchMessages:(NSString *)query completion:(void (^)(NSArray *))completion {
	__weak typeof(self) weakSelf = self;
	[self sendFunction:[[TDSearchMessages alloc] initWithChatList:nil query:query ?: @""
														   offset:@""
															limit:50
														   filter:nil
												   chatTypeFilter:nil
														  minDate:0
														  maxDate:0]
		typedCompletion:^(TDFoundMessages *answer, TDError *error) {
			TGClient *strongSelf = weakSelf;
			NSMutableArray *out = [NSMutableArray array];
			for (TDMessage *message in answer.messages) {
				NSMutableDictionary *flat = [TGFlattenMessage(message.rawJSON, TGCurrentFlattenContext()) mutableCopy];
				if (!flat)
					continue;
				flat[@"chatId"] = @(message.chatId);
				flat[@"chatTitle"] = [strongSelf titleForChat:message.chatId] ?: @"";
				[out addObject:flat];
			}
			if (completion)
				completion(out);
		}];
}

- (void)searchInChat:(int64_t)chatId
				  query:(NSString *)query
			   threadId:(int64_t)threadId
	directMessagesTopic:(int64_t)directMessagesTopicId
			 savedTopic:(int64_t)savedTopicId
		  fromMessageId:(int64_t)fromMessageId
				  limit:(NSInteger)limit
			 completion:(void (^)(NSArray *, int64_t, NSInteger))completion {
	TDMessageTopic *topic = TGTopicMessageTopic(threadId, directMessagesTopicId, savedTopicId,
		TGHistoryChatIsForum(self, chatId));
	[self sendFunction:[[TDSearchChatMessages alloc] initWithChatId:chatId topicId:topic query:query ?: @""
														   senderId:nil
													  fromMessageId:fromMessageId
															 offset:0
															  limit:(int32_t)(limit > 0 ? limit : 50)
															 filter:nil]
		typedCompletion:^(TDFoundChatMessages *answer, TDError *error) {
			if (!completion)
				return;
			completion(TGHistoryFlattened(answer.messages), answer.nextFromMessageId, answer.totalCount);
		}];
}

- (void)searchInSecretChat:(int64_t)chatId
					 query:(NSString *)query
					offset:(NSString *)offset
					 limit:(NSInteger)limit
				completion:(void (^)(NSArray *, NSString *, NSInteger))completion {
	[self sendFunction:[[TDSearchSecretMessages alloc] initWithChatId:chatId query:query ?: @""
															   offset:offset ?: @""
																limit:(int32_t)(limit > 0 ? limit : 50)
															   filter:nil]
		typedCompletion:^(TDFoundMessages *answer, TDError *error) {
			if (!completion)
				return;
			completion(TGHistoryFlattened(answer.messages), answer.nextOffset ?: @"", answer.totalCount);
		}];
}

- (NSString *)titleForChat:(int64_t)chatId {
	return [self chatForId:chatId].title;
}

- (void)historyForChat:(int64_t)chatId
				 limit:(NSInteger)limit
			completion:(void (^)(NSArray *))completion {
	[self historyForChat:chatId limit:limit onlyLocal:NO completion:completion];
}

- (void)historyForChat:(int64_t)chatId
				 limit:(NSInteger)limit
			 onlyLocal:(BOOL)onlyLocal
			completion:(void (^)(NSArray *))completion {
	[self historyForChat:chatId limit:limit onlyLocal:onlyLocal
				progress:nil
			  completion:completion];
}

- (void)historyForChat:(int64_t)chatId
				 limit:(NSInteger)limit
			 onlyLocal:(BOOL)onlyLocal
			  progress:(void (^)(NSArray *))progress
			completion:(void (^)(NSArray *))completion {
	int64_t head = [self chatForId:chatId].lastMessage.identifier;
	if (head != 0) {
		[self pipelinedHistoryForChat:chatId head:head limit:limit
							onlyLocal:onlyLocal
							 progress:progress
						   completion:completion];
		return;
	}

	[self fetchHistoryChunkForChat:chatId
					 fromMessageId:0
							 limit:limit
						 onlyLocal:onlyLocal
						 collected:[NSMutableArray array]
						  progress:progress
						completion:completion];
}

- (void)pipelinedHistoryForChat:(int64_t)chatId
						   head:(int64_t)head
						  limit:(NSInteger)limit
					  onlyLocal:(BOOL)onlyLocal
					   progress:(void (^)(NSArray *))progress
					 completion:(void (^)(NSArray *))completion {
	__block NSArray<TDMessage *> *newest = nil;
	__block NSArray<TDMessage *> *below = nil;
	__block BOOL newestFailed = NO;
	__block BOOL belowFailed = NO;
	__block BOOL finished = NO;
	__weak typeof(self) weakSelf = self;

	void (^join)(void) = ^{
		if (finished)
			return;
		BOOL enough = newest && (NSInteger)newest.count >= limit;
		if (!enough && (!newest || !below))
			return;
		finished = YES;
		TGClient *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (newestFailed && belowFailed) {
			if (completion)
				completion(nil);
			return;
		}
		[strongSelf finishPipelinedHistoryForChat:chatId head:head
										   newest:(newest ?: @[])
			below:(below ?: @[])
			limit:limit
										onlyLocal:onlyLocal
										 progress:progress
									   completion:completion];
	};

	[self sendFunction:[[TDGetChatHistory alloc] initWithChatId:chatId fromMessageId:0 offset:0
														  limit:(int32_t)limit
													  onlyLocal:onlyLocal]
		typedCompletion:^(TDMessages *answer, TDError *error) {
			if (answer) {
				newest = answer.messages;
			} else {
				newest = @[];
				newestFailed = YES;
			}
			TGMarkOpenStage([NSString stringWithFormat:@"getChatHistory(%@) head of %lu",
				onlyLocal ? @"local" : @"net", (unsigned long)newest.count]);
			join();
		}];

	[self sendFunction:[[TDGetChatHistory alloc] initWithChatId:chatId fromMessageId:head offset:0
														  limit:(int32_t)limit
													  onlyLocal:onlyLocal]
		typedCompletion:^(TDMessages *answer, TDError *error) {
			if (answer) {
				below = answer.messages;
			} else {
				below = @[];
				belowFailed = YES;
			}
			TGMarkOpenStage([NSString stringWithFormat:@"getChatHistory(%@) page of %lu",
				onlyLocal ? @"local" : @"net", (unsigned long)below.count]);
			join();
		}];
}

- (void)finishPipelinedHistoryForChat:(int64_t)chatId
								 head:(int64_t)head
							   newest:(NSArray<TDMessage *> *)newest
								below:(NSArray<TDMessage *> *)below
								limit:(NSInteger)limit
							onlyLocal:(BOOL)onlyLocal
							 progress:(void (^)(NSArray *))progress
						   completion:(void (^)(NSArray *))completion {
	int64_t reached = newest.count ? newest.lastObject.identifier : head;
	NSArray<TDMessage *> *merged = reached > head ? newest : TGHistoryMergeMessages(newest, below);

	NSMutableArray<TDMessage *> *collected = [NSMutableArray arrayWithArray:merged];

	int64_t oldest = merged.count ? merged.lastObject.identifier : 0;
	if ((NSInteger)collected.count >= limit || oldest == 0) {
		if (completion)
			completion(TGHistoryFlattened(TGHistoryOldestFirst(collected, limit)));
		return;
	}

	NSArray *soFar = progress ? TGHistoryFlattened(TGHistoryOldestFirst(collected, limit)) : nil;
	[self fetchHistoryChunkForChat:chatId
					 fromMessageId:oldest
							 limit:limit
						 onlyLocal:onlyLocal
						 collected:collected
						  progress:progress
						completion:completion];
	if (progress)
		progress(soFar);
}

- (void)fetchHistoryChunkForChat:(int64_t)chatId
				   fromMessageId:(int64_t)fromMessageId
						   limit:(NSInteger)limit
					   onlyLocal:(BOOL)onlyLocal
					   collected:(NSMutableArray<TDMessage *> *)collected
						progress:(void (^)(NSArray *))progress
					  completion:(void (^)(NSArray *))completion {
	__weak typeof(self) weakSelf = self;
	NSInteger requestLimit = limit - (NSInteger)collected.count;
	[self sendFunction:[[TDGetChatHistory alloc] initWithChatId:chatId fromMessageId:fromMessageId offset:0
														  limit:(int32_t)requestLimit
													  onlyLocal:onlyLocal]
		typedCompletion:^(TDMessages *answer, TDError *error) {
			TGClient *strongSelf = weakSelf;
			NSArray<TDMessage *> *msgs = answer.messages;

			TGMarkOpenStage([NSString stringWithFormat:@"getChatHistory(%@) chunk of %lu",
				onlyLocal ? @"local" : @"net", (unsigned long)msgs.count]);

			if (!strongSelf || !answer) {
				if (completion)
					completion(collected.count ? TGHistoryFlattened(TGHistoryOldestFirst(collected, 0)) : nil);
				return;
			}
			if (msgs.count == 0) {
				if (completion)
					completion(TGHistoryFlattened(TGHistoryOldestFirst(collected, 0)));
				return;
			}

			[collected addObjectsFromArray:msgs];

			int64_t oldest = msgs.lastObject.identifier;
			if ((NSInteger)collected.count >= limit || oldest == 0) {
				if (completion)
					completion(TGHistoryFlattened(TGHistoryOldestFirst(collected, 0)));
				return;
			}

			NSArray *soFar = progress ? TGHistoryFlattened(TGHistoryOldestFirst(collected, 0)) : nil;
			[strongSelf fetchHistoryChunkForChat:chatId
								   fromMessageId:oldest
										   limit:limit
									   onlyLocal:onlyLocal
									   collected:collected
										progress:progress
									  completion:completion];
			if (progress)
				progress(soFar);
		}];
}

- (void)historyForChat:(int64_t)chatId
				thread:(int64_t)threadId
		 aroundMessage:(int64_t)anchorMessageId
				 newer:(NSInteger)newerWanted
				 limit:(NSInteger)limit
			 onlyLocal:(BOOL)onlyLocal
			  progress:(void (^)(NSArray *))progress
			completion:(void (^)(NSArray *))completion {
	if (anchorMessageId == 0 || limit <= 1) {
		[self historyForChat:chatId thread:threadId limit:limit onlyLocal:onlyLocal
					progress:progress
				  completion:completion];
		return;
	}
	if (threadId != 0 && onlyLocal) {
		if (completion)
			completion(@[]);
		return;
	}

	NSInteger newer = newerWanted;
	if (newer > limit - 1)
		newer = limit - 1;
	if (newer < 0)
		newer = 0;
	NSInteger older = limit - newer;

	__block NSArray<TDMessage *> *above = nil;
	__block NSArray<TDMessage *> *below = nil;
	__block BOOL waitingAbove = (newer > 0);
	__block BOOL waitingBelow = YES;
	__weak typeof(self) weakSelf = self;

	void (^join)(void) = ^{
		if (waitingAbove || waitingBelow)
			return;
		TGClient *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf finishAnchoredHistoryForChat:chatId thread:threadId
										   above:(above ?: @[])
			below:(below ?: @[])
			limit:limit
									   onlyLocal:onlyLocal
										progress:progress
									  completion:completion];
	};

	if (newer > 0)
		[self sendFunction:[self historyRequestForChat:chatId thread:threadId
												  from:anchorMessageId
												offset:-newer
												 limit:newer
											 onlyLocal:onlyLocal]
			typedCompletion:^(TDMessages *answer, TDError *error) {
				above = answer.messages ?: @[];
				TGMarkOpenStage([NSString stringWithFormat:
						@"getChatHistory(%@) %lu newer than the anchor",
					onlyLocal ? @"local" : @"net", (unsigned long)above.count]);
				waitingAbove = NO;
				join();
			}];

	[self sendFunction:[self historyRequestForChat:chatId thread:threadId
											  from:anchorMessageId
											offset:0
											 limit:older
										 onlyLocal:onlyLocal]
		typedCompletion:^(TDMessages *answer, TDError *error) {
			below = answer.messages ?: @[];
			TGMarkOpenStage([NSString stringWithFormat:
					@"getChatHistory(%@) %lu at and under the anchor",
				onlyLocal ? @"local" : @"net", (unsigned long)below.count]);
			waitingBelow = NO;
			join();
		}];
}

- (void)finishAnchoredHistoryForChat:(int64_t)chatId
							  thread:(int64_t)threadId
							   above:(NSArray<TDMessage *> *)above
							   below:(NSArray<TDMessage *> *)below
							   limit:(NSInteger)limit
						   onlyLocal:(BOOL)onlyLocal
							progress:(void (^)(NSArray *))progress
						  completion:(void (^)(NSArray *))completion {
	NSArray<TDMessage *> *merged = TGHistoryMergeMessages(above, below);
	if (!merged.count) {
		[self historyForChat:chatId thread:threadId limit:limit onlyLocal:onlyLocal
					progress:progress
				  completion:completion];
		return;
	}

	NSMutableArray<TDMessage *> *collected = [NSMutableArray arrayWithArray:merged];

	int64_t oldest = merged.lastObject.identifier;
	if ((NSInteger)collected.count >= limit || oldest == 0 || threadId != 0) {
		if (completion)
			completion(TGHistoryFlattened(TGHistoryOldestFirst(collected, 0)));
		return;
	}

	NSArray *soFar = progress ? TGHistoryFlattened(TGHistoryOldestFirst(collected, 0)) : nil;
	[self fetchHistoryChunkForChat:chatId
					 fromMessageId:oldest
							 limit:limit
						 onlyLocal:onlyLocal
						 collected:collected
						  progress:progress
						completion:completion];
	if (progress)
		progress(soFar);
}

static NSMutableDictionary *TGChatOpenPrefetchSlots(void) {
	static NSMutableDictionary *slots = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{ slots = [NSMutableDictionary dictionary]; });
	return slots;
}

static NSString *TGChatOpenPrefetchKey(int64_t chatId, int64_t anchorMessageId,
	NSInteger newerWanted, NSInteger limit) {
	return [NSString stringWithFormat:@"%lld/%lld/%ld/%ld", chatId, anchorMessageId,
		(long)newerWanted, (long)limit];
}

- (void)prefetchLocalHistoryForChat:(int64_t)chatId
					  aroundMessage:(int64_t)anchorMessageId
							  newer:(NSInteger)newerWanted
							  limit:(NSInteger)limit {
	NSString *key = TGChatOpenPrefetchKey(chatId, anchorMessageId, newerWanted, limit);
	NSMutableDictionary *slots = TGChatOpenPrefetchSlots();
	if (slots[key])
		return;

	NSMutableDictionary *slot = [NSMutableDictionary dictionary];
	slot[@"waiters"] = [NSMutableArray array];
	slots[key] = slot;

	[self historyForChat:chatId thread:0 aroundMessage:anchorMessageId newer:newerWanted
				   limit:limit
			   onlyLocal:YES
				progress:nil completion:^(NSArray *messages) {
					slot[@"messages"] = messages ?: @[];
					NSArray *waiters = [slot[@"waiters"] copy];
					[slot[@"waiters"] removeAllObjects];
					for (void (^waiter)(NSArray *) in waiters)
						waiter(messages);
				}];
}

- (BOOL)attachToPrefetchedHistoryForChat:(int64_t)chatId
						   aroundMessage:(int64_t)anchorMessageId
								   newer:(NSInteger)newerWanted
								   limit:(NSInteger)limit
							  completion:(void (^)(NSArray *))completion {
	NSString *key = TGChatOpenPrefetchKey(chatId, anchorMessageId, newerWanted, limit);
	NSMutableDictionary *slots = TGChatOpenPrefetchSlots();
	NSMutableDictionary *slot = slots[key];
	if (!slot)
		return NO;

	[slots removeObjectForKey:key];
	NSArray *messages = slot[@"messages"];
	if (messages) {
		if (completion)
			completion(messages);
		return YES;
	}
	if (completion)
		[slot[@"waiters"] addObject:[completion copy]];
	slots[key] = slot;
	return YES;
}

- (void)resetHistoryPrefetchCachesForAccountSwitch {
	[TGChatOpenPrefetchSlots() removeAllObjects];
}

@end
