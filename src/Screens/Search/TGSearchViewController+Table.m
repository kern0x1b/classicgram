#import "TDError.h"
#import "TGClient+Contacts.h"
#import "TGStringTruncation.h"
#import "TGClient+ChatState.h"
#import "TGSearchViewController.h"
#import "TGActionSheet.h"
#import "TGActionSheetIndexBuilder.h"
#import "TGClient+Files.h"
#import "TGClient+TDSenders.h"
#import "TGSearchViewControllerInternal.h"
#import "TGSearchCalendarViewController.h"
#import "TGSearchResultItem.h"
#import "TGSearchResultItemBuilder.h"
#import "TGTableRow.h"
#import "TGTableSection.h"
#import "TGTableCategoryHeaderData.h"
#import "AppDelegate.h"
#import "TGImageDecode.h"
#import "TGChatViewController.h"
#import "TGClient+Search.h"
#import "TGChatSummary.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import <QuartzCore/QuartzCore.h>
#import "UIView+SafeTint.h"
#import "TGAlertView.h"
#import "TGFriendlyError.h"
#import "TGSearchService.h"
#import "TGSettingsService.h"
#import "TGContactsService.h"
#import "TGProfileService.h"
#import "TGFileDownloadService.h"

@implementation TGSearchViewController (Table)

- (void)setNeedsResultsReload {
	if (!self.resultsReload)
		self.resultsReload = [[TGTableReloadCoalescer alloc] initWithTableView:self.tableView];
	[self.resultsReload setNeedsReload];
}

#pragma mark - model

- (void)rebuildSections {
	self.sections = [self buildSectionModels];
	[self refreshScreen];
}

- (NSArray *)buildSectionModels {
	NSMutableArray *built = [NSMutableArray array];
	if (_scopedChatId && ![self hasActiveQuery]) {
		[built addObject:@{@"title" : (_scopedChatTitle ?: TGStr_ChatList_UnnamedChat()),
			@"rows" : @[ @{@"title" : TGStr_Chat_JumpToDate(),
				@"subtitle" : TGStr_SharedMedia_CalendarTooltip(),
				@"action" : @"calendar",
				@"chatId" : @0,
				@"isGroup" : @NO,
				@"fileId" : [NSNull null]} ]}];
		if (self.liveLocations.count)
			[built addObject:@{@"title" : TGStr_Search_LiveLocations(),
				@"rows" : self.liveLocations,
				@"messages" : @YES}];
		return built;
	}
	if (![self hasActiveQuery]) {
		if (self.topPeers.count)
			[built addObject:@{@"title" : TGStr_DialogList_RecentTitlePeople(), @"rows" : self.topPeers}];

		NSMutableArray *rows = [NSMutableArray array];
		NSMutableSet *seen = [NSMutableSet set];
		for (NSDictionary *r in self.recents) {
			int64_t chatId = [r[@"chatId"] longLongValue];
			if (!chatId || [seen containsObject:@(chatId)])
				continue;
			[seen addObject:@(chatId)];
			[rows addObject:@{@"title" : (r[@"title"] ?: @""),
				@"subtitle" : @"",
				@"chatId" : (r[@"chatId"] ?: @0),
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
		if (rows.count)
			[built addObject:@{@"title" : TGStr_DialogList_SearchSectionRecent(), @"rows" : rows, @"recent" : @YES}];

		if (self.tmeLinks.count)
			[built addObject:@{@"title" : TGStr_Search_RecentLinks(), @"rows" : self.tmeLinks}];

		NSMutableArray *tagRows = [NSMutableArray array];
		for (id entry in self.recentTags) {
			NSString *entryString = [entry isKindOfClass:NSString.class] ? entry : nil;
			if (!entryString.length)
				continue;
			NSString *tag = ([entryString hasPrefix:@"#"] || [entryString hasPrefix:@"$"])
				? entryString
				: [@"#" stringByAppendingString:entryString];
			[tagRows addObject:@{@"title" : tag,
				@"subtitle" : @"",
				@"hashtag" : tag,
				@"chatId" : @0,
				@"isGroup" : @NO,
				@"fileId" : [NSNull null]}];
		}
		if (tagRows.count)
			[built addObject:@{@"title" : TGStr_Search_RecentHashtags(), @"rows" : tagRows, @"tags" : @YES}];
	} else {
		NSMutableArray *localHits = [NSMutableArray array];
		[localHits addObjectsFromArray:self.chatHits];
		[localHits addObjectsFromArray:self.contactHits];
		if (localHits.count)
			[built addObject:@{@"title" : @"", @"rows" : localHits, @"noHeader" : @YES}];
		if (self.recentMatches.count)
			[built addObject:@{@"title" : TGStr_DialogList_SearchSectionRecent(), @"rows" : self.recentMatches}];
		if (self.globalHits.count)
			[built addObject:@{@"title" : TGStr_DialogList_SearchSectionGlobal(), @"rows" : self.globalHits}];
		if (self.hashtagHits.count)
			[built addObject:@{@"title" : TGStr_Search_Hashtags(), @"rows" : self.hashtagHits, @"usedHashtags" : @YES}];
		if (self.messageHits.count) {
			NSString *title = TGStr_DialogList_SearchSectionMessages();
			if (_scopedChatId) {
				title = TGStr_DialogList_SearchSectionMessagesIn((_scopedChatTitle ?: TGStr_ChatList_UnnamedChat()));
				if (_dateAnchored && _anchorLabel.length)
					title = TGStr_DialogList_SearchSectionFromSuffix(title, _anchorLabel);
				if (_tagEmoji.length)
					title = [NSString stringWithFormat:@"%@ %@", title, _tagEmoji];
				if (_senderName.length)
					title = TGStr_DialogList_SearchSectionFromSuffix(title, _senderName);
			} else if ([[self class] isTagQuery:_query]) {
				title = TGStr_DialogList_SearchSectionPublicPosts();
			} else {
				if (_scope != 0)
					title = [[self class] scopeTitles][_scope];
				if (_chatTypeIndex != 0)
					title = TGStr_DialogList_SearchSectionInSuffix(title, [[self class] chatTypeTitles][_chatTypeIndex]);
			}
			[built addObject:@{@"title" : title, @"rows" : self.messageHits, @"paged" : @YES, @"messages" : @YES}];
		}
	}
	return built;
}

#pragma mark - sections and rows

- (TGTableSection *)sectionForInfo:(NSDictionary *)info index:(NSUInteger)index first:(BOOL)first {
	NSString *identifier = [NSString stringWithFormat:@"search-section-%lu", (unsigned long)index];
	TGTableSection *section = [TGTableSection sectionWithIdentifier:identifier header:nil footer:nil];
	if (![info[@"noHeader"] boolValue]) {
		section.headerSlotData = [self categoryHeaderForInfo:info first:first];
		section.headerSlotHeight = kSearchSectionHeight;
	}

	BOOL isMessage = [info[@"messages"] boolValue];
	BOOL removable = [info[@"tags"] boolValue] || [info[@"recent"] boolValue] || [info[@"usedHashtags"] boolValue];
	NSArray *rows = [info[@"rows"] isKindOfClass:NSArray.class] ? info[@"rows"] : @[];
	NSUInteger rowIndex = 0;
	for (NSDictionary *row in rows) {
		if (![row isKindOfClass:NSDictionary.class])
			continue;
		NSString *rowIdentifier = [NSString stringWithFormat:@"%@-row-%lu", identifier, (unsigned long)rowIndex++];
		TGTableRow *tableRow = [self tableRowForRow:row isMessage:isMessage identifier:rowIdentifier];
		if (removable) {
			__weak typeof(self) weakSelf = self;
			tableRow.removeAction = ^{ [weakSelf removeModelRow:row]; };
			tableRow.removeTitle = TGStr_Appearance_RemoveTheme();
		}
		[section addRow:tableRow];
	}

	if ([info[@"paged"] boolValue]) {
		__weak typeof(self) weakSelf = self;
		section.hasMore = YES;
		section.loadMoreAction = ^{ [weakSelf loadMoreIfPossible]; };
	}
	return section;
}

- (TGTableCategoryHeaderData *)categoryHeaderForInfo:(NSDictionary *)info first:(BOOL)first {
	TGTableCategoryHeaderData *header = [[TGTableCategoryHeaderData alloc] init];
	header.title = [info[@"title"] isKindOfClass:NSString.class] ? info[@"title"] : nil;
	header.first = first;
	BOOL isRecent = [info[@"recent"] boolValue];
	BOOL isTags = [info[@"tags"] boolValue];
	if (isRecent || isTags) {
		__weak typeof(self) weakSelf = self;
		header.actionTitle = TGStr_WebSearch_RecentSectionClear();
		if (isTags) {
			header.actionBlock = ^{ [weakSelf clearRecentTags]; };
		} else {
			header.actionBlock = ^{ [weakSelf clearRecents]; };
		}
	}
	return header;
}

- (TGTableRow *)tableRowForRow:(NSDictionary *)row isMessage:(BOOL)isMessage identifier:(NSString *)identifier {
	TGSearchResultItem *item = [TGSearchResultItemBuilder itemFromRow:row isMessage:isMessage];
	if (!item.avatarIsPrecomputed) {
		int64_t chatId = item.avatarColourId;
		NSString *title = item.avatarTitle;
		NSNumber *fileId = item.avatarFileId;
		__weak typeof(self) weakSelf = self;
		item.avatarProvider = ^UIImage *(CGFloat size) {
			return [weakSelf avatarForChat:chatId title:title fileId:fileId size:size];
		};
	}

	CGFloat height = isMessage ? kSearchMessageRowHeight : kSearchRowHeight;
	TGTableRow *tableRow = [TGTableRow componentRowWithIdentifier:identifier height:(NSInteger)height data:item];
	__weak typeof(self) weakSelf = self;
	tableRow.action = ^{ [weakSelf performRowAction:row]; };
	if ([row[@"chatId"] longLongValue]) {
		tableRow.longPressAction = ^{ [weakSelf presentRowActionsForRow:row identifier:identifier]; };
	}
	return tableRow;
}

- (void)forgetUsedHashtag:(NSString *)hashtag {
	if (hashtag.length) {
		__weak typeof(self) weakSelf = self;
		[TGSearchService removeRecentHashtagWithHashtag:hashtag completion:^(__unused TDOk *ok, TDError *error) {
			TGSearchViewController *strongSelf = weakSelf;
			if (strongSelf && error)
				[strongSelf showSearchFailure:error];
		}];
	}
	NSMutableArray *kept = [NSMutableArray array];
	for (NSDictionary *old in self.hashtagHits) {
		if ([old[@"usedHashtag"] isEqualToString:hashtag])
			continue;
		[kept addObject:old];
	}
	self.hashtagHits = kept;
	[self rebuildSections];
}

- (void)removeModelRow:(NSDictionary *)row {
	NSString *tag = [row[@"hashtag"] isKindOfClass:NSString.class] ? row[@"hashtag"] : nil;
	if (!tag.length) {
		[self forgetRecentChat:[row[@"chatId"] longLongValue]];
		return;
	}
	NSString *usedTag = [row[@"usedHashtag"] isKindOfClass:NSString.class] ? row[@"usedHashtag"] : nil;
	if (usedTag.length) {
		[self forgetUsedHashtag:usedTag];
		return;
	}
	__weak typeof(self) weakSelf = self;
	[TGSearchService removeSearchedForTagWithTag:tag completion:^(__unused TDOk *ok, TDError *error) {
		TGSearchViewController *strongSelf = weakSelf;
		if (strongSelf && error)
			[strongSelf showSearchFailure:error];
	}];
	NSMutableArray *kept = [NSMutableArray array];
	for (id entry in self.recentTags) {
		NSString *entryString = [entry isKindOfClass:NSString.class] ? entry : nil;
		if (!entryString.length)
			continue;
		NSString *candidate = ([entryString hasPrefix:@"#"] || [entryString hasPrefix:@"$"])
			? entryString
			: [@"#" stringByAppendingString:entryString];
		if ([candidate isEqualToString:tag])
			continue;
		[kept addObject:entry];
	}
	self.recentTags = kept;
	[self rebuildSections];
}

#pragma mark - avatars and navigation

- (UIImage *)avatarForChat:(int64_t)chatId
					 title:(NSString *)title
					fileId:(NSNumber *)fileId
					  size:(CGFloat)size {
	NSString *cacheKey = [fileId isKindOfClass:NSNumber.class]
		? [NSString stringWithFormat:@"%@_%d", fileId, (int)size]
		: nil;
	UIImage *cached = cacheKey ? self.avatars[cacheKey] : nil;
	if (cached)
		return cached;

	if (cacheKey && ![self.avatarsRequested containsObject:cacheKey]) {
		[self.avatarsRequested addObject:cacheKey];
		__weak typeof(self) weakSelf = self;
		[TGFileDownloadService downloadFile:fileId.longLongValue completion:^(NSString *path) {
			if (!path.length)
				return;
			dispatch_async(TGImageDecodeQueue(), ^{
				UIImage *photo = nil;
				@autoreleasepool {
					photo = TGDecodeSquareThumbnail(path, size);
				}
				if (!photo)
					return;
				dispatch_async(dispatch_get_main_queue(), ^{
					TGSearchViewController *strongSelf = weakSelf;
					if (!strongSelf)
						return;
					strongSelf.avatars[cacheKey] = photo;
					[strongSelf setNeedsResultsReload];
				});
			});
		}];
	}

	return [TGIcons avatarWithInitials:
			(title.length ? TGSafeFirstCharacter(title).uppercaseString : @"?")
								  size:size
							  colourId:chatId];
}

- (void)openChat:(int64_t)chatId title:(NSString *)title isGroup:(BOOL)isGroup focusMessageId:(int64_t)focusMessageId {
	if (!chatId)
		return;
	TGChatViewController *chat = [[TGChatViewController alloc] init];
	chat.chatId = chatId;
	chat.chatTitle = title;
	chat.group = isGroup;
	chat.focusMessageId = focusMessageId;
	[self.navigationController pushViewController:chat animated:YES];
}

- (void)openRecentLinkRow:(NSDictionary *)row {
	NSString *title = [row[@"title"] isKindOfClass:NSString.class] ? row[@"title"] : nil;
	BOOL isGroup = [row[@"isGroup"] boolValue];
	int64_t chatId = [row[@"chatId"] longLongValue];
	int64_t userId = [row[@"userId"] longLongValue];
	__weak typeof(self) weakSelf = self;

	if (chatId) {
		[self rememberRecent:@{@"chatId" : @(chatId),
			@"title" : title,
			@"isGroup" : @(isGroup)}];
		[self openChat:chatId title:title isGroup:isGroup focusMessageId:0];
		return;
	}

	if (userId) {
		[TGContactsService privateChatWithUser:userId completion:^(int64_t createdChatId, TDError *error) {
			TGSearchViewController *strongSelf = weakSelf;
			if (!strongSelf || !createdChatId)
				return;
			[strongSelf rememberRecent:@{@"chatId" : @(createdChatId),
				@"title" : title,
				@"isGroup" : @NO}];
			[strongSelf openChat:createdChatId title:title isGroup:NO focusMessageId:0];
		}];
		return;
	}

	NSString *username = [row[@"username"] isKindOfClass:NSString.class] ? row[@"username"] : nil;
	if (!username.length)
		return;
	[TGSettingsService chatWithUsername:username
							 completion:^(int64_t chatId, NSString *resolvedTitle, TDError *error) {
								 TGSearchViewController *strongSelf = weakSelf;
								 if (!strongSelf)
									 return;
								 if (error) {
									 [[[TGAlertView alloc] initWithTitle:@"" message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()) delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
									 return;
								 }
								 NSString *name = resolvedTitle.length ? resolvedTitle : title;
								 [strongSelf rememberRecent:@{@"chatId" : @(chatId),
									 @"title" : name,
									 @"isGroup" : @(isGroup)}];
								 [strongSelf openChat:chatId title:name isGroup:isGroup focusMessageId:0];
							 }];
}

- (void)performRowAction:(NSDictionary *)row {
	[self.view endEditing:YES];

	NSString *action = [row[@"action"] isKindOfClass:NSString.class] ? row[@"action"] : nil;
	if ([action isEqualToString:@"calendar"]) {
		[self openCalendarForChat:_scopedChatId
							title:(_scopedChatTitle)
						  isGroup:_scopedIsGroup];
		return;
	}

	NSString *tmeUrl = [row[@"tmeUrl"] isKindOfClass:NSString.class] ? row[@"tmeUrl"] : nil;
	if (tmeUrl.length) {
		[self openRecentLinkRow:row];
		return;
	}

	NSString *hashtag = [row[@"hashtag"] isKindOfClass:NSString.class] ? row[@"hashtag"] : nil;
	if (hashtag.length) {
		[self setSearchText:hashtag];
		[self applySearchQuery:hashtag];
		[self focusSearchField];
		return;
	}

	NSString *title = [row[@"title"] isKindOfClass:NSString.class] ? row[@"title"] : nil;
	BOOL isGroup = [row[@"isGroup"] boolValue];
	int64_t chatId = [row[@"chatId"] longLongValue];
	int64_t focusMessageId = [row[@"messageId"] longLongValue];
	if (chatId) {
		if ([row[@"unknownType"] boolValue]) {
			__weak typeof(self) weakSelf = self;
			TGClient *client = [TGClient shared];
			[client chatSummaryForChatId:chatId completion:^(TGChatSummary *chat, TDError *error) {
				TGSearchViewController *strongSelf = weakSelf;
				if (!strongSelf)
					return;
				if (error) {
					[[[TGAlertView alloc] initWithTitle:@"" message:TGStr_Login_UnknownError() delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
					return;
				}
				BOOL group = chat.isGroup || chat.isChannel;
				[strongSelf rememberRecent:@{@"chatId" : @(chatId),
					@"title" : chat.title,
					@"isGroup" : @(group)}];
				[strongSelf openChat:chatId title:chat.title isGroup:group focusMessageId:focusMessageId];
			}];
			return;
		}
		[self rememberRecent:row];
		[self openChat:chatId title:title isGroup:isGroup focusMessageId:focusMessageId];
		return;
	}

	int64_t userId = [row[@"userId"] longLongValue];
	if (!userId)
		return;

	__weak typeof(self) weakSelf = self;
	[TGContactsService privateChatWithUser:userId completion:^(int64_t createdChatId, TDError *error) {
		TGSearchViewController *strongSelf = weakSelf;
		if (!strongSelf || !createdChatId)
			return;
		[strongSelf rememberRecent:@{@"chatId" : @(createdChatId),
			@"title" : title,
			@"isGroup" : @NO}];
		[strongSelf openChat:createdChatId title:title isGroup:NO focusMessageId:0];
	}];
}

#pragma mark - per-row actions

- (void)presentRowActionsForRow:(NSDictionary *)row identifier:(NSString *)identifier {
	int64_t chatId = [row[@"chatId"] longLongValue];
	if (!chatId)
		return;

	_sheetKind = kSheetRowActions;
	_sheetChatId = chatId;
	_sheetChatTitle = [row[@"title"] isKindOfClass:NSString.class] ? row[@"title"] : nil;
	_sheetIsGroup = [row[@"isGroup"] boolValue];
	_sheetIsTopPeer = [row[@"isTopPeer"] boolValue];

	NSMutableArray *otherTitles = [NSMutableArray arrayWithArray:@[
		TGStr_SavedMessages_OpenChat(),
		TGStr_Conversation_SearchPlaceholder(),
		TGStr_Chat_JumpToDate() ]];
	if (_sheetIsTopPeer)
		[otherTitles addObject:TGStr_ChatList_Context_RemoveFromRecents()];

	NSInteger destructiveButtonIndex, cancelButtonIndex;
	UIActionSheet *sheet = [TGActionSheetIndexBuilder
				sheetWithTitle:_sheetChatTitle
					  delegate:self
				   otherTitles:otherTitles
			  destructiveIndex:(_sheetIsTopPeer ? (NSInteger)otherTitles.count - 1 : -1)
				   cancelTitle:TGStr_Common_Cancel()
		destructiveButtonIndex:&destructiveButtonIndex
			 cancelButtonIndex:&cancelButtonIndex];
	[self.view endEditing:YES];
	[sheet tg_showFromRect:[self rectForRowWithIdentifier:identifier] inView:self.tableView];
}

- (void)actionSheet:(UIActionSheet *)actionSheet clickedButtonAtIndex:(NSInteger)buttonIndex {
	NSInteger kind = _sheetKind;
	_sheetKind = kSheetRowActions;

	if (kind == kSheetSender) {
		if (buttonIndex == 0) {
			if (_senderUserId)
				[self applySender:0 name:nil];
		} else if (buttonIndex > 0 &&
			buttonIndex <= (NSInteger)self.senderCandidates.count) {
			NSDictionary *person = self.senderCandidates[buttonIndex - 1];
			int64_t userId = [person[@"userId"] longLongValue];
			if (userId != _senderUserId)
				[self applySender:userId name:person[@"name"]];
		}
		[self focusSearchField];
		return;
	}

	int64_t chatId = _sheetChatId;
	NSString *title = _sheetChatTitle;
	BOOL isGroup = _sheetIsGroup;
	BOOL isTopPeer = _sheetIsTopPeer;
	_sheetChatId = 0;
	_sheetIsTopPeer = NO;
	if (!chatId)
		return;
	if (buttonIndex == 0) {
		[self rememberRecent:@{@"chatId" : @(chatId), @"title" : (title ?: @""), @"isGroup" : @(isGroup)}];
		[self openChat:chatId title:title isGroup:isGroup focusMessageId:0];
		return;
	}
	if (buttonIndex == 1) {
		[self enterChatScope:chatId title:title isGroup:isGroup];
		return;
	}
	if (buttonIndex == 2) {
		[self openCalendarForChat:chatId title:title isGroup:isGroup];
		return;
	}
	if (buttonIndex == 3 && isTopPeer)
		[self forgetTopPeer:chatId];
}

@end
