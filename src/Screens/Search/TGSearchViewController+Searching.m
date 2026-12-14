#import "TDLib.h"
#import "TGChatDerivation.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+ChatStore.h"
#import "TDLib.h"
#import "TGChatDerivation.h"
#import "TGClient+ChatManagement.h"
#import "TGDateUtils.h"
#import "TGClient+ChatState.h"
#import "TGSearchViewController.h"
#import "TGSearchViewControllerInternal.h"
#import "TGSearchAuthorLine.h"
#import "TGSearchChatHits.h"
#import "TGSearchCalendarViewController.h"
#import "TGSearchResultCell.h"
#import "TGSearchMessageCell.h"
#import "AppDelegate.h"
#import "TGImageDecode.h"
#import "TGClient+Search.h"
#import "TGMessageModel.h"
#import "TGSearchDerivation.h"
#import "TGChatSummary.h"
#import "TGClient+ChatList.h"
#import "TGClient+SecretChats.h"
#import "TGClient+TDSenders.h"
#import "TGSearchService.h"
#import "TGAlertView.h"
#import "TGFriendlyError.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import <QuartzCore/QuartzCore.h>
#import "UIView+SafeTint.h"
#import "TGStringTruncation.h"
#import "TGAccountManager.h"
#import "TGContactsService.h"
#import "TGSettingsService.h"
#import "TGProfileService.h"
#import "TGChatService.h"
#import "TGMessageService.h"

static const NSTimeInterval kGlobalSearchDebounce = 0.35;

@implementation TGSearchViewController (Searching)

#pragma mark - recents

- (void)loadRecents {
	NSArray *stored = [[NSUserDefaults standardUserDefaults]
		arrayForKey:[TGAccountManager defaultsKey:kSearchRecentsKey]];
	NSMutableArray *clean = [NSMutableArray array];
	for (id entry in stored) {
		if (![entry isKindOfClass:NSDictionary.class])
			continue;
		NSDictionary *row = entry;
		if (![row[@"chatId"] isKindOfClass:NSNumber.class] || [row[@"chatId"] longLongValue] == 0)
			continue;
		if (![row[@"title"] isKindOfClass:NSString.class])
			continue;
		[clean addObject:row];
	}
	self.recents = clean;
}

- (void)rememberRecent:(NSDictionary *)row {
	if ([row[@"chatId"] longLongValue] == 0)
		return;
	NSMutableArray *updated = [NSMutableArray array];
	[updated addObject:@{@"chatId" : row[@"chatId"] ?: @0,
		@"title" : row[@"title"] ?: @"",
		@"isGroup" : @([row[@"isGroup"] boolValue])}];
	for (NSDictionary *old in self.recents) {
		if ([old[@"chatId"] longLongValue] == [row[@"chatId"] longLongValue])
			continue;
		if (updated.count >= kSearchRecentsLimit)
			break;
		[updated addObject:old];
	}
	self.recents = updated;
	[[NSUserDefaults standardUserDefaults] setObject:updated
											  forKey:[TGAccountManager defaultsKey:kSearchRecentsKey]];
	[[NSUserDefaults standardUserDefaults] synchronize];
	__weak typeof(self) weakSelf = self;
	[TGSearchService addRecentlyFoundChatWithChatId:([row[@"chatId"] longLongValue]) completion:^(__unused TDOk *ok, TDError *error) {
		TGSearchViewController *strongSelf = weakSelf;
		if (strongSelf && error)
			[strongSelf showSearchFailure:error];
	}];
}

- (void)forgetRecentChat:(int64_t)chatId {
	if (!chatId)
		return;
	NSMutableArray *kept = [NSMutableArray array];
	for (NSDictionary *old in self.recents) {
		if ([old[@"chatId"] longLongValue] == chatId)
			continue;
		[kept addObject:old];
	}
	self.recents = kept;
	[[NSUserDefaults standardUserDefaults] setObject:kept
											  forKey:[TGAccountManager defaultsKey:kSearchRecentsKey]];
	[[NSUserDefaults standardUserDefaults] synchronize];

	NSMutableArray *keptRemote = [NSMutableArray array];
	for (TGChatSummary *old in self.remoteRecents) {
		if (old.chatId == chatId)
			continue;
		[keptRemote addObject:old];
	}
	self.remoteRecents = keptRemote;
	__weak typeof(self) weakSelf = self;
	[TGSearchService removeRecentlyFoundChatWithChatId:chatId completion:^(__unused TDOk *ok, TDError *error) {
		TGSearchViewController *strongSelf = weakSelf;
		if (strongSelf && error)
			[strongSelf showSearchFailure:error];
	}];
	[self rebuildSections];
}

- (void)forgetTopPeer:(int64_t)chatId {
	if (!chatId)
		return;
	NSMutableArray *kept = [NSMutableArray array];
	for (NSDictionary *old in self.topPeers) {
		if ([old[@"chatId"] longLongValue] == chatId)
			continue;
		[kept addObject:old];
	}
	self.topPeers = kept;
	[TGChatService removeTopChat:chatId];
	[self rebuildSections];
}

- (void)clearRecentTags {
	__weak typeof(self) weakSelf = self;
	[TGSearchService clearRecentTagsWithCompletion:^(TDError *error) {
		TGSearchViewController *strongSelf = weakSelf;
		if (strongSelf && error)
			[strongSelf showSearchFailure:error];
	}];
	self.recentTags = @[];
	[self rebuildSections];
}

- (void)clearRecents {
	self.recents = @[];
	self.remoteRecents = @[];
	__weak typeof(self) weakSelf = self;
	[TGSearchService clearRecentlyFoundChatsWithCompletion:^(__unused TDOk *ok, TDError *error) {
		TGSearchViewController *strongSelf = weakSelf;
		if (strongSelf && error)
			[strongSelf showSearchFailure:error];
	}];
	[[NSUserDefaults standardUserDefaults]
		removeObjectForKey:[TGAccountManager defaultsKey:kSearchRecentsKey]];
	[[NSUserDefaults standardUserDefaults] synchronize];
	[self rebuildSections];
}

- (void)showSearchFailure:(TDError *)error {
	[[[TGAlertView alloc] initWithTitle:@"" message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()) delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
}

#pragma mark - searching

- (void)applySearchQuery:(NSString *)query {
	NSString *trimmed = [(query) stringByTrimmingCharactersInSet:
			[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if ([trimmed isEqualToString:_query])
		return;

	_query = trimmed;
	_generation++;
	_pending = 0;
	_loadingMore = NO;
	_messagesOffset = @"";
	_messagesFromId = 0;
	_dateAnchored = NO;
	_anchorLabel = nil;
	_debouncing = [self hasActiveQuery];

	self.messageHits = @[];
	self.globalHits = @[];
	self.hashtagHits = @[];
	self.recentMatches = @[];
	[self runLocalSearch];
	[self matchRecentsForQuery:_query generation:_generation];

	if (!_debouncing)
		return;

	NSInteger generation = _generation;
	NSString *query_ = _query;
	__weak typeof(self) weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kGlobalSearchDebounce * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{
			TGSearchViewController *strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (generation == strongSelf->_generation)
				strongSelf->_debouncing = NO;
			[strongSelf runServerSearch:query_ generation:generation];
		});
}

- (void)rebuildContactKeys {
	NSMutableArray *keys = [NSMutableArray arrayWithCapacity:self.contacts.count];
	for (TDUser *u in self.contacts) {
		NSString *first = u.firstName;
		NSString *last = u.lastName;
		NSString *username = u.usernames.activeUsernames.firstObject;
		NSString *name = [[first stringByAppendingString:
				(last.length ? [@" " stringByAppendingString:last] : @"")]
			stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
		if (!name.length)
			name = username;
		if (!name.length)
			continue;
		int64_t userId = u.identifier;
		if (!userId)
			continue;
		[keys addObject:@{@"name" : name,
			@"folded" : [name lowercaseString],
			@"foldedUsername" : [username lowercaseString],
			@"firstName" : (first.length ? first : last),
			@"lastName" : (first.length ? last : @""),
			@"userId" : @(userId)}];
	}
	_contactKeys = keys;
}

- (void)setContacts:(NSArray *)contacts {
	_contacts = contacts;
	[self rebuildContactKeys];
}

- (void)runLocalSearch {
	if (!_query.length || _scope != 0 || _scopedChatId ||
		[[self class] isTagQuery:_query]) {
		self.chatHits = @[];
		self.contactHits = @[];
		[self rebuildSections];
		return;
	}

	NSTimeInterval startedAt = TGPerfLogging()
		? [NSDate timeIntervalSinceReferenceDate]
		: 0;
	NSString *needle = [_query lowercaseString];
	self.chatHits = @[];
	[self searchOwnChatsLocallyForQuery:_query generation:_generation];

	NSMutableArray *people = [NSMutableArray array];
	for (NSDictionary *u in _contactKeys) {
		NSString *foldedUsername = u[@"foldedUsername"];
		if ([u[@"folded"] rangeOfString:needle].location == NSNotFound &&
			!(foldedUsername.length &&
				[foldedUsername rangeOfString:needle].location != NSNotFound))
			continue;
		int64_t userId = [u[@"userId"] longLongValue];
		[people addObject:@{@"title" : u[@"name"],
			@"subtitle" : @"",
			@"firstName" : u[@"firstName"],
			@"lastName" : u[@"lastName"],
			@"userId" : u[@"userId"],
			@"chatId" : @0,
			@"isGroup" : @NO,
			@"fileId" : ([TGSettingsService photoFileIdForUserId:userId] ?: [NSNull null])}];
	}
	self.contactHits = people;
	if (startedAt > 0)
		NSLog(@"PERF local search \"%@\" over %lu contacts in %.1f ms",
			_query, (unsigned long)_contactKeys.count,
			([NSDate timeIntervalSinceReferenceDate] - startedAt) * 1000.0);

	[self rebuildSections];
}

- (void)searchOwnChatsLocallyForQuery:(NSString *)query generation:(NSUInteger)generation {
	__weak typeof(self) weakSelf = self;
	[TGChatService searchOwnChatsWithQuery:query limit:100 completion:^(NSArray<TGChatSummary *> *chats, TDError *error) {
		TGSearchViewController *strongSelf = weakSelf;
		if (!strongSelf || generation != strongSelf->_generation)
			return;

		NSMutableArray *rows = [NSMutableArray array];
		for (TGChatSummary *chat in error ? @[] : chats) {
			NSString *title = chat.title;
			if (!chat.chatId || !title.length)
				continue;
			[rows addObject:@{@"title" : title,
				@"subtitle" : @"",
				@"chatId" : @(chat.chatId),
				@"isGroup" : @(chat.isGroup || chat.isChannel),
				@"fileId" : (chat.photoFileId ? chat.photoFileId : [NSNull null])}];
		}
		strongSelf.chatHits = TGSearchChatHitsMerged(rows, strongSelf.chatHits);
		if (strongSelf->_chatSearchPending == 0)
			[strongSelf dedupeGlobalHitsAgainstChatHitsIfBothSearchesFinished];
		[strongSelf rebuildSections];
	}];
}

- (NSArray *)recentRows {
	NSMutableArray *rows = [NSMutableArray array];
	NSMutableSet *seen = [NSMutableSet set];
	for (NSDictionary *r in self.recents) {
		int64_t chatId = [r[@"chatId"] longLongValue];
		NSString *title = [r[@"title"] isKindOfClass:NSString.class] ? r[@"title"] : nil;
		if (!chatId || !title.length || [seen containsObject:@(chatId)])
			continue;
		[seen addObject:@(chatId)];
		[rows addObject:@{@"title" : title,
			@"subtitle" : @"",
			@"chatId" : @(chatId),
			@"isGroup" : @([r[@"isGroup"] boolValue]),
			@"fileId" : ([TGProfileService photoFileIdForChat:chatId]
					?: [NSNull null])}];
	}
	for (TGChatSummary *r in self.remoteRecents) {
		int64_t chatId = r.chatId;
		NSString *title = r.title;
		if (!chatId || !title.length || [seen containsObject:@(chatId)])
			continue;
		[seen addObject:@(chatId)];
		[rows addObject:@{@"title" : title,
			@"subtitle" : @"",
			@"chatId" : @(chatId),
			@"isGroup" : @(r.isGroup || r.isChannel),
			@"fileId" : (r.photoFileId ? r.photoFileId : [NSNull null])}];
	}
	return rows;
}

- (void)matchRecentsForQuery:(NSString *)query generation:(NSUInteger)generation {
	if (!query.length || _scopedChatId || [[self class] isTagQuery:query]) {
		self.recentMatches = @[];
		return;
	}
	NSArray *rows = [self recentRows];
	if (!rows.count) {
		self.recentMatches = @[];
		return;
	}
	NSMutableArray *titles = [NSMutableArray array];
	for (NSDictionary *row in rows)
		[titles addObject:row[@"title"]];

	__weak typeof(self) weakSelf = self;
	[TGMessageService indexesOfStrings:titles
						 matchingPrefix:query
								  limit:6
							 completion:^(NSArray *indexes) {
								 TGSearchViewController *strongSelf = weakSelf;
								 if (!strongSelf || generation != strongSelf->_generation)
									 return;
								 NSMutableArray *matched = [NSMutableArray array];
								 for (NSNumber *index in indexes) {
									 if (![index isKindOfClass:NSNumber.class])
										 continue;
									 NSInteger i = [index integerValue];
									 if (i < 0 || i >= (NSInteger)rows.count)
										 continue;
									 [matched addObject:rows[i]];
								 }
								 strongSelf.recentMatches = matched;
								 [strongSelf rebuildSections];
							 }];
}

- (NSString *)shortDateFor:(NSNumber *)stamp {
	if (![stamp isKindOfClass:NSNumber.class] || [stamp doubleValue] < 1)
		return @"";
	NSDate *date = [NSDate dateWithTimeIntervalSince1970:[stamp doubleValue]];
	BOOL today = fabs([date timeIntervalSinceNow]) < 12 * 3600;
	int seconds = (int)[stamp doubleValue];
	return today ? [TGDateUtils stringForShortTime:seconds]
				 : [TGDateUtils stringForDayOfMonth:seconds dayOfMonth:NULL];
}

static NSString *TGSearchSenderName(TDMessage *message) {
	TDMessageSender *sender = message.senderId;
	if ([sender isKindOfClass:TDMessageSenderUser.class]) {
		int64_t userId = ((TDMessageSenderUser *)sender).userId;
		return userId ? [TGContactsService nameForUserId:userId] : nil;
	}
	if ([sender isKindOfClass:TDMessageSenderChat.class]) {
		int64_t senderChatId = ((TDMessageSenderChat *)sender).chatId;
		if (senderChatId && senderChatId != message.chatId)
			return [TGChatService chatForId:senderChatId].title;
	}
	return nil;
}

- (NSArray *)rowsForMessages:(NSArray<TGMessagePresentation *> *)presentations inChat:(BOOL)inChat saved:(BOOL)saved {
	NSMutableArray *rows = [NSMutableArray array];
	for (TGMessagePresentation *presentation in presentations) {
		TDMessage *m = presentation.message;
		int64_t chatId = saved ? (m.chatId ?: _scopedChatId) : m.chatId;
		if (!chatId)
			continue;
		NSString *chatTitle = saved ? (_scopedChatTitle) : ([TGChatService chatForId:chatId].title);
		NSString *sender = saved ? @"" : (TGSearchSenderName(m));
		NSString *text = saved ? TGSavedPreview(m) : TGSearchTextForContent(m.content);
		BOOL outgoing = !saved && m.isOutgoing;
		NSString *title = inChat
			? (sender.length ? sender : (chatTitle.length ? chatTitle : TGStr_Watch_MessageView_Title()))
			: (chatTitle.length ? chatTitle : (sender.length ? sender : TGStr_ChatList_UnnamedChat()));
		NSString *author = TGSearchResultShowsAuthorLine(chatTitle, sender, outgoing, inChat)
			? (outgoing ? TGStr_DialogList_You() : sender)
			: @"";
		[rows addObject:@{@"title" : title,
			@"subtitle" : text,
			@"author" : author,
			@"date" : [self shortDateFor:@(m.date)],
			@"chatId" : @(chatId),
			@"messageId" : @(m.identifier),
			@"isGroup" : @NO,
			@"unknownType" : @YES,
			@"fileId" : ([TGProfileService photoFileIdForChat:chatId] ?: [NSNull null])}];
	}
	return rows;
}

- (void)appendMessageRows:(NSArray *)rows {
	if (!rows.count)
		return;
	NSInteger start = self.messageHits.count;
	NSMutableArray *all = [NSMutableArray arrayWithArray:self.messageHits];
	[all addObjectsFromArray:rows];
	self.messageHits = all;
	[self centreSnippetsFrom:start generation:_generation];
}

- (void)centreSnippetsFrom:(NSUInteger)start generation:(NSUInteger)generation {
	if (_query.length < 2 || [[self class] isTagQuery:_query])
		return;
	NSInteger end = start + 6;
	if (end > self.messageHits.count)
		end = self.messageHits.count;

	for (NSInteger i = start; i < end; i++) {
		NSDictionary *row = self.messageHits[i];
		NSString *text = [row[@"subtitle"] isKindOfClass:NSString.class] ? row[@"subtitle"] : nil;
		if (text.length < 80)
			continue;
		__weak typeof(self) weakSelf = self;
		[TGMessageService positionOfQuote:_query
									inText:text
								completion:^(NSInteger position) {
									TGSearchViewController *strongSelf = weakSelf;
									if (!strongSelf || generation != strongSelf->_generation || position < 40)
										return;
									if (i >= strongSelf.messageHits.count || strongSelf.messageHits[i] != row)
										return;
									NSInteger from = (NSUInteger)position - 20;
									NSString *tail = TGSafeSubstringFromIndex(text, (NSUInteger)from);
									if (tail.length > 140)
										tail = TGSafeSubstringToIndex(tail, 140);
									NSMutableDictionary *updated = [NSMutableDictionary dictionaryWithDictionary:row];
									updated[@"subtitle"] = [@"..." stringByAppendingString:tail];
									NSMutableArray *all = [NSMutableArray arrayWithArray:strongSelf.messageHits];
									all[i] = updated;
									strongSelf.messageHits = all;
									[strongSelf rebuildSections];
								}];
	}
}

- (void)runServerSearch:(NSString *)query generation:(NSUInteger)generation {
	if (generation != _generation)
		return;
	if (![self hasActiveQuery])
		return;

	if (_scopedChatId) {
		_pending = 1;
		[self rebuildSections];
		if ((_tagEmoji.length || _tagCustomEmojiId) && [self scopeIsSavedMessages])
			[self loadTaggedSavedMessagesPage:query generation:generation];
		else
			[self loadChatMessagesPage:query generation:generation];
		return;
	}

	if ([[self class] isTagQuery:query]) {
		_pending = 2;
		[self rebuildSections];
		[self loadTagMessagesPage:query generation:generation];
		[self loadHashtagSuggestions:query generation:generation];
		return;
	}

	if (_scope != 0) {
		_pending = 1;
		[self rebuildSections];
		[self loadGlobalMessagesPage:query generation:generation];
		return;
	}

	BOOL alsoSearchOwnChats = [self localChatListIsShort];
	_pending = alsoSearchOwnChats ? 3 : 2;
	_chatSearchPending = alsoSearchOwnChats ? 2 : 1;
	[self rebuildSections];
	[self loadGlobalMessagesPage:query generation:generation];
	[self searchPublicChats:query generation:generation];
	if (alsoSearchOwnChats)
		[self searchChatsOnServer:query generation:generation];
}

- (void)loadGlobalMessagesPage:(NSString *)query generation:(NSUInteger)generation {
	NSString *offset = _messagesOffset;
	__weak typeof(self) weakSelf = self;
	void (^handler)(NSArray *, NSString *) = ^(NSArray *messages, NSString *nextOffset) {
		TGSearchViewController *strongSelf = weakSelf;
		if (!strongSelf || generation != strongSelf->_generation)
			return;
		[strongSelf appendMessageRows:[strongSelf rowsForMessages:messages inChat:NO saved:NO]];
		strongSelf->_messagesOffset = [nextOffset isKindOfClass:NSString.class] ? nextOffset : nil;
		strongSelf->_loadingMore = NO;
		if (strongSelf->_pending > 0)
			strongSelf->_pending--;
		[strongSelf rebuildSections];
	};

	TDSearchMessagesChatTypeFilter *chatType = [[self class] chatTypeForIndex:_chatTypeIndex];
	NSInteger minDate = 0;
	if (chatType || minDate || self.archiveOnly) {
		[TGMessageService searchMessagesWithQuery:query
											filter:[[self class] filterForScope:_scope]
										  chatType:chatType
										   minDate:minDate
										   maxDate:0
									   archiveOnly:self.archiveOnly
											offset:offset
											 limit:40
										completion:handler];
		return;
	}
	[TGMessageService searchMessagesWithQuery:query
										filter:[[self class] filterForScope:_scope]
										offset:offset
									completion:handler];
}

- (void)loadChatMessagesPage:(NSString *)query generation:(NSUInteger)generation {
	int64_t chatId = _scopedChatId;
	__weak typeof(self) weakSelf = self;

	if (query.length && [TGContactsService isSecretChat:chatId]) {
		NSString *offset = _messagesOffset;
		[TGMessageService searchSecretMessagesInChat:chatId
												query:query
											   filter:[[self class] filterForScope:_scope]
											   offset:offset
												limit:40
										   completion:^(NSArray *messages, NSString *nextOffset,
											   NSInteger totalCount) {
											   TGSearchViewController *strongSelf = weakSelf;
											   if (!strongSelf || generation != strongSelf->_generation)
												   return;
											   [strongSelf appendMessageRows:[strongSelf rowsForMessages:messages inChat:YES saved:NO]];
											   strongSelf->_messagesOffset = [nextOffset isKindOfClass:NSString.class]
												   ? nextOffset
												   : nil;
											   strongSelf->_messagesFromId = strongSelf->_messagesOffset.length ? 1 : 0;
											   strongSelf->_loadingMore = NO;
											   if (strongSelf->_pending > 0)
												   strongSelf->_pending--;
											   [strongSelf rebuildSections];
										   }];
		return;
	}

	[TGMessageService searchMessagesInChat:chatId
									  query:query
							   senderUserId:_senderUserId
									 filter:[[self class] filterForScope:_scope]
							  fromMessageId:_messagesFromId
									  limit:40
								 completion:^(NSArray *messages, int64_t nextFromMessageId,
									 NSInteger totalCount) {
									 TGSearchViewController *strongSelf = weakSelf;
									 if (!strongSelf || generation != strongSelf->_generation)
										 return;
									 [strongSelf appendMessageRows:[strongSelf rowsForMessages:messages inChat:YES saved:NO]];
									 strongSelf->_messagesFromId = nextFromMessageId;
									 strongSelf->_loadingMore = NO;
									 if (strongSelf->_pending > 0)
										 strongSelf->_pending--;
									 [strongSelf rebuildSections];
								 }];
}

- (void)loadTagMessagesPage:(NSString *)tag generation:(NSUInteger)generation {
	NSString *offset = _messagesOffset;
	__weak typeof(self) weakSelf = self;
	[TGMessageService searchPublicMessagesWithTag:tag
											offset:offset
											 limit:40
										completion:^(NSArray *messages, NSString *nextOffset) {
											TGSearchViewController *strongSelf = weakSelf;
											if (!strongSelf || generation != strongSelf->_generation)
												return;
											[strongSelf appendMessageRows:[strongSelf rowsForMessages:messages inChat:NO saved:NO]];
											strongSelf->_messagesOffset = [nextOffset isKindOfClass:NSString.class] ? nextOffset : nil;
											strongSelf->_loadingMore = NO;
											if (strongSelf->_pending > 0)
												strongSelf->_pending--;
											[strongSelf rebuildSections];
										}];
}

- (void)loadHashtagSuggestions:(NSString *)tag generation:(NSUInteger)generation {
	NSString *prefix = [tag substringFromIndex:1];
	__weak typeof(self) weakSelf = self;
	[TGMessageService searchHashtagsWithPrefix:prefix limit:10 completion:^(NSArray<NSString *> *hashtags, TDError *error) {
		TGSearchViewController *strongSelf = weakSelf;
		if (!strongSelf || generation != strongSelf->_generation)
			return;
		NSMutableArray *rows = [NSMutableArray array];
		for (NSString *entryString in hashtags) {
			if (!entryString.length)
				continue;
			[rows addObject:@{@"title" : [@"#" stringByAppendingString:entryString],
				@"subtitle" : @"",
				@"hashtag" : [@"#" stringByAppendingString:entryString],
				@"usedHashtag" : entryString,
				@"chatId" : @0,
				@"isGroup" : @NO,
				@"fileId" : [NSNull null]}];
		}
		strongSelf.hashtagHits = error ? @[] : rows;
		if (strongSelf->_pending > 0)
			strongSelf->_pending--;
		[strongSelf rebuildSections];
	}];
}

- (void)loadMoreIfPossible {
	if (_loadingMore || _pending > 0 || ![self hasActiveQuery])
		return;
	NSInteger generation = _generation;
	if (_scopedChatId) {
		if (!_messagesFromId)
			return;
		_loadingMore = YES;
		if ((_tagEmoji.length || _tagCustomEmojiId) && [self scopeIsSavedMessages])
			[self loadTaggedSavedMessagesPage:_query generation:generation];
		else
			[self loadChatMessagesPage:_query generation:generation];
		return;
	}
	if (!_messagesOffset.length)
		return;
	_loadingMore = YES;
	if ([[self class] isTagQuery:_query])
		[self loadTagMessagesPage:_query generation:generation];
	else
		[self loadGlobalMessagesPage:_query generation:generation];
}

- (void)searchPublicChats:(NSString *)query generation:(NSUInteger)generation {
	__weak typeof(self) weakSelf = self;
	NSString *type = nil;
	if (_chatTypeIndex == 3)
		type = @"channel";
	[TGChatService searchPublicChatsWithQuery:query
								  type:type
							completion:^(NSArray<TGChatSummary *> *chats, TDError *error) {
								TGSearchViewController *strongSelf = weakSelf;
								if (!strongSelf || generation != strongSelf->_generation)
									return;

								NSMutableSet *known = [NSMutableSet set];
								for (NSDictionary *row in strongSelf.chatHits)
									[known addObject:@([row[@"chatId"] longLongValue])];

								NSArray<TGChatSummary *> *found = error ? @[] : chats;
								NSMutableArray *rows = [NSMutableArray array];
								for (TGChatSummary *chat in found) {
									int64_t chatId = chat.chatId;
									NSString *title = chat.title;
									if (!chatId || !title.length || [known containsObject:@(chatId)])
										continue;
									if (strongSelf->_chatTypeIndex == 1 && !chat.isPrivate)
										continue;
									if (strongSelf->_chatTypeIndex == 2 && !chat.isGroup)
										continue;
									if (strongSelf->_chatTypeIndex == 3 && !chat.isChannel)
										continue;
									[known addObject:@(chatId)];

									NSString *subtitle = chat.username.length
										? [@"@" stringByAppendingString:chat.username]
										: @"";
									NSInteger members = chat.memberCount.integerValue;
									if (members > 0) {
										NSString *count = chat.isChannel
											? TGStr_Conversation_StatusSubscribers(members)
											: TGStr_Conversation_StatusMembers(members);
										subtitle = subtitle.length
											? [NSString stringWithFormat:@"%@, %@", subtitle, count]
											: count;
									}
									[rows addObject:@{@"title" : title,
										@"subtitle" : subtitle,
										@"chatId" : @(chatId),
										@"isGroup" : @(chat.isGroup || chat.isChannel),
										@"fileId" : (chat.photoFileId ? chat.photoFileId : [NSNull null])}];
									if (rows.count >= 8)
										break;
								}

								strongSelf.globalHits = rows;
								if (strongSelf->_chatSearchPending > 0)
									strongSelf->_chatSearchPending--;
								if (strongSelf->_chatSearchPending == 0)
									[strongSelf dedupeGlobalHitsAgainstChatHitsIfBothSearchesFinished];
								if (strongSelf->_pending > 0)
									strongSelf->_pending--;
								[strongSelf rebuildSections];
							}];
}

- (BOOL)localChatListIsShort {
	return [TGSettingsService chats].count < 50;
}

- (void)searchChatsOnServer:(NSString *)query generation:(NSUInteger)generation {
	__weak typeof(self) weakSelf = self;
	[TGChatService searchChatsOnServerWithQuery:query limit:20 completion:^(NSArray<TGChatSummary *> *chats, TDError *error) {
		TGSearchViewController *strongSelf = weakSelf;
		if (!strongSelf || generation != strongSelf->_generation)
			return;

		NSMutableSet *known = [NSMutableSet set];
		for (NSDictionary *row in strongSelf.chatHits)
			[known addObject:@([row[@"chatId"] longLongValue])];

		NSArray<TGChatSummary *> *found = error ? @[] : chats;
		NSMutableArray *extra = [NSMutableArray array];
		for (TGChatSummary *chat in found) {
			int64_t chatId = chat.chatId;
			NSString *title = chat.title;
			if (!chatId || !title.length || [known containsObject:@(chatId)])
				continue;
			[known addObject:@(chatId)];
			[extra addObject:@{@"title" : title,
				@"subtitle" : @"",
				@"chatId" : @(chatId),
				@"isGroup" : @(chat.isGroup || chat.isChannel),
				@"fileId" : (chat.photoFileId ? chat.photoFileId : [NSNull null])}];
		}
		if (extra.count)
			strongSelf.chatHits = [strongSelf.chatHits arrayByAddingObjectsFromArray:extra];
		if (strongSelf->_chatSearchPending > 0)
			strongSelf->_chatSearchPending--;
		if (strongSelf->_chatSearchPending == 0)
			[strongSelf dedupeGlobalHitsAgainstChatHitsIfBothSearchesFinished];
		if (strongSelf->_pending > 0)
			strongSelf->_pending--;
		[strongSelf rebuildSections];
	}];
}

- (void)dedupeGlobalHitsAgainstChatHitsIfBothSearchesFinished {
	if (!self.globalHits.count || !self.chatHits.count)
		return;
	NSMutableSet *chatHitIds = [NSMutableSet set];
	for (NSDictionary *row in self.chatHits)
		[chatHitIds addObject:@([row[@"chatId"] longLongValue])];
	NSMutableArray *filtered = [NSMutableArray array];
	for (NSDictionary *row in self.globalHits) {
		if ([chatHitIds containsObject:@([row[@"chatId"] longLongValue])])
			continue;
		[filtered addObject:row];
	}
	if (filtered.count != self.globalHits.count)
		self.globalHits = filtered;
}

@end
