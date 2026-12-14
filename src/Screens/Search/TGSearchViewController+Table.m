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
#import "TGSearchListBridge.h"
#import "TGSearchRowModel.h"
#import "TGSearchResultItem.h"
#import "TGSearchResultItemBuilder.h"
#import "TGSearchCalendarViewController.h"
#import "TGSearchResultItem.h"
#import "TGSearchResultItemBuilder.h"
#import "TGSearchResultCellStyle.h"
#import "TGTableRow.h"
#import "TGTableSection.h"
#import "TGTableCategoryHeaderData.h"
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
#import "TGChatService.h"
#import "TGSavedMessagesText.h"
#import "TGCustomEmojiCache.h"
#import "TDLib.h"

@implementation TGSearchViewController (Table)

- (void)setNeedsResultsReload {
	if (!self.resultsReload)
		self.resultsReload = [[TGTableReloadCoalescer alloc] initWithTableView:self.tableView];
	[self.resultsReload setNeedsReload];
}

#pragma mark - model

- (void)rebuildSections {
	self.sections = [self buildSectionModels];
	self.list.rowsModels = [self buildRowModels];
	self.list.tagsModels = [self buildTagModels];
	[self refreshScreen];
}

- (NSArray *)buildTagModels {
	NSMutableArray *models = [NSMutableArray array];
	if (!_scopedChatId)
		return models;
	for (NSUInteger index = 0; index < self.savedTags.count; index++) {
		TDSavedMessagesTag *tag = self.savedTags[index];
		NSString *emoji = TGSavedTagEmoji(tag);
		int64_t customId = TGSavedTagCustomEmojiId(tag);
		NSString *label = tag.label;
		NSString *title = customId ? label : (label.length ? [NSString stringWithFormat:@"%@ %@", emoji, label] : emoji);
		if (tag.countValue > 0)
			title = title.length ? [NSString stringWithFormat:@"%@ %d", title, tag.countValue] : [NSString stringWithFormat:@"%d", tag.countValue];
		TGSearchRowModel *model = [[TGSearchRowModel alloc] init];
		model.title = title ?: @"";
		if (customId) {
			model.image = TGCustomEmojiCachedImage(customId);
			if (!model.image)
				TGCustomEmojiRequestImage(customId);
		}
		model.tagIndex = (NSInteger)index;
		[models addObject:model];
	}
	return models;
}

- (BOOL)isSelectedTagsModel:(TGSearchRowModel *)model {
	if (model.tagIndex < 0 || model.tagIndex >= (NSInteger)self.savedTags.count)
		return NO;
	return [self tagIsSelected:self.savedTags[(NSUInteger)model.tagIndex]];
}

- (NSArray *)buildRowModels {
	NSMutableArray *models = [NSMutableArray array];
	NSUInteger counter = 0;
	NSUInteger sectionIndex = 0;
	for (NSDictionary *info in self.sections) {
		if (![info isKindOfClass:NSDictionary.class]) {
			sectionIndex++;
			continue;
		}
		NSArray *rows = [info[@"rows"] isKindOfClass:NSArray.class] ? info[@"rows"] : @[];
		BOOL isMessage = [info[@"messages"] boolValue];
		BOOL removable = [info[@"tags"] boolValue] || [info[@"recent"] boolValue] || [info[@"usedHashtags"] boolValue];
		TGSearchClear clear = [info[@"tags"] boolValue] ? TGSearchClearRecentTags
			: ([info[@"recent"] boolValue] ? TGSearchClearRecents : TGSearchClearNone);
		NSString *title = [info[@"noHeader"] boolValue] ? @"" : (info[@"title"] ?: @"");
		BOOL first = (sectionIndex == 0);
		for (NSDictionary *row in rows) {
			if (![row isKindOfClass:NSDictionary.class])
				continue;
			TGSearchRowModel *model = [[TGSearchRowModel alloc] init];
			model.rowId = [NSString stringWithFormat:@"r.%lu", (unsigned long)counter++];
			model.sectionTitle = title ?: @"";
			model.first = first;
			model.clearKind = clear;
			model.isMessage = isMessage;
			model.generic = !isMessage;
			model.removable = removable;
			model.source = row;
			TGSearchResultItem *item = [TGSearchResultItemBuilder itemFromRow:row isMessage:isMessage
																		style:[[TGSearchResultCellStyle alloc] init]];
			if (!item.avatarIsPrecomputed) {
				int64_t colourId = item.avatarColourId;
				NSString *avatarTitle = item.avatarTitle;
				NSNumber *fileId = item.avatarFileId;
				__weak typeof(self) weakSelf = self;
				item.avatarProvider = ^UIImage *(CGFloat size) {
					return [weakSelf avatarForChat:colourId title:avatarTitle fileId:fileId size:size];
				};
			}
			model.row = item;
			[models addObject:model];
		}
		sectionIndex++;
	}
	return models;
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

#pragma mark - bridge rows

- (void)selectRowsModel:(TGSearchRowModel *)model {
	[self performRowAction:model.source];
}

- (void)longPressRowsModel:(TGSearchRowModel *)model {
	[self presentRowActionsForRow:model.source identifier:[NSString stringWithFormat:@"row_%@", model.rowId]];
}

- (void)removeRowsModel:(TGSearchRowModel *)model {
	[self removeModelRow:model.source];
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
									 [[[TGAlertView alloc] initWithTitle:TGStr_Toast_CouldNotOpenLink() message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()) delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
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
			[TGChatService chatSummaryForChatId:chatId completion:^(TGChatSummary *chat, TDError *error) {
				TGSearchViewController *strongSelf = weakSelf;
				if (!strongSelf)
					return;
				if (error) {
					[[[TGAlertView alloc] initWithTitle:TGStr_Toast_CouldNotOpenLink() message:TGStr_Login_UnknownError() delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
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
