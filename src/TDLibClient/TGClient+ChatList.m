#import "TGClient+ChatState.h"
#import "TGClient+ChatList.h"
#import "TGClient+Private.h"
#import "TGClient+SecretChats.h"
#import "TGClient+TypedAnswer.h"
#import "TGFlattenChatList.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDError.h"
#import "TDOk.h"
#import "TDChat.h"
#import "TDChats.h"
#import "TDChatList.h"
#import "TDChatLists.h"
#import "TDChatFolder.h"
#import "TDChatFolderIcon.h"
#import "TDChatFolderInfo.h"
#import "TDChatFolderInviteLink.h"
#import "TDChatFolderInviteLinkInfo.h"
#import "TDChatFolderInviteLinks.h"
#import "TDChatFolderName.h"
#import "TDCount.h"
#import "TDArchiveChatListSettings.h"
#import "TDRecommendedChatFolder.h"
#import "TDRecommendedChatFolders.h"
#import "TDInternalLinkType.h"
#import "TDInternalLinkTypeChatFolderInvite.h"
#import "TDTopChatCategoryUsers.h"
#import "TDMessage.h"
#import "TDMessageSourceChatList.h"
#import "TDAddChatToList.h"
#import "TDAddChatFolderByInviteLink.h"
#import "TDAddRecentlyFoundChat.h"
#import "TDCheckChatFolderInviteLink.h"
#import "TDClearAllDraftMessages.h"
#import "TDClearRecentlyFoundChats.h"
#import "TDCreateChatFolder.h"
#import "TDCreateChatFolderInviteLink.h"
#import "TDDeleteChatFolder.h"
#import "TDDeleteChatFolderInviteLink.h"
#import "TDEditChatFolder.h"
#import "TDEditChatFolderInviteLink.h"
#import "TDGetArchiveChatListSettings.h"
#import "TDGetChat.h"
#import "TDGetChatFolder.h"
#import "TDGetChatFolderChatCount.h"
#import "TDGetChatFolderChatsToLeave.h"
#import "TDGetChatFolderDefaultIconName.h"
#import "TDGetChatFolderInviteLinks.h"
#import "TDGetChatFolderNewChats.h"
#import "TDGetChatListsToAddChat.h"
#import "TDGetChats.h"
#import "TDGetChatsForChatFolderInviteLink.h"
#import "TDGetInternalLinkType.h"
#import "TDGetRecommendedChatFolders.h"
#import "TDGetTopChats.h"
#import "TDLoadChats.h"
#import "TDProcessChatFolderNewChats.h"
#import "TDReadChatList.h"
#import "TDRemoveRecentlyFoundChat.h"
#import "TDRemoveTopChat.h"
#import "TDReorderChatFolders.h"
#import "TDSetPinnedChats.h"
#import "TDToggleChatFolderTags.h"
#import "TDToggleChatIsMarkedAsUnread.h"
#import "TDToggleChatIsPinned.h"
#import "TDViewMessages.h"

static TDError *TGCLFailure(NSString *message) {
	return [[TDError alloc] initWithCode:400 message:message];
}

static NSArray *TGNumberArray(id value) {
	if (![value isKindOfClass:NSArray.class])
		return @[];
	NSMutableArray *out = [NSMutableArray array];
	for (id item in value) {
		if ([item isKindOfClass:NSNumber.class])
			[out addObject:item];
	}
	return out;
}

static TDChatFolder *TGCLChatFolderFromRow(NSDictionary *row) {
	if (![row isKindOfClass:NSDictionary.class])
		row = @{};
	NSString *title = [row[@"title"] isKindOfClass:NSString.class] ? row[@"title"] : @"";
	NSString *icon = [row[@"icon"] isKindOfClass:NSString.class] ? row[@"icon"] : @"";
	NSNumber *colorId = [row[@"colorId"] isKindOfClass:NSNumber.class] ? row[@"colorId"] : @(-1);
	TDChatFolderName *name = TGChatFolderNameForTitle(row[@"wireName"], title);
	TDChatFolderIcon *folderIcon = [[TDChatFolderIcon alloc] initWithName:icon];
	return [[TDChatFolder alloc] initWithName:name
										 icon:folderIcon
									  colorId:[colorId intValue]
								  isShareable:[row[@"isShareable"] boolValue]
								pinnedChatIds:TGNumberArray(row[@"pinnedChatIds"])
							  includedChatIds:TGNumberArray(row[@"includedChatIds"])
							  excludedChatIds:TGNumberArray(row[@"excludedChatIds"])
								 excludeMuted:[row[@"excludeMuted"] boolValue]
								  excludeRead:[row[@"excludeRead"] boolValue]
							  excludeArchived:[row[@"excludeArchived"] boolValue]
							  includeContacts:[row[@"includeContacts"] boolValue]
						   includeNonContacts:[row[@"includeNonContacts"] boolValue]
								  includeBots:[row[@"includeBots"] boolValue]
								includeGroups:[row[@"includeGroups"] boolValue]
							  includeChannels:[row[@"includeChannels"] boolValue]];
}

NSString *const TGChatFoldersDidChangeNotification = @"TGChatFoldersDidChangeNotification";
NSString *const TGUnreadMessageCountDidChangeNotification = @"TGUnreadMessageCountDidChangeNotification";
NSString *const TGUnreadChatCountDidChangeNotification = @"TGUnreadChatCountDidChangeNotification";

static NSMutableSet *TGMarkedUnreadChatIds(void) {
	static NSMutableSet *set = nil;
	if (!set)
		set = [[NSMutableSet alloc] init];
	return set;
}

static void TGSetMarkedUnread(TGClient *client, int64_t chatId, BOOL marked) {
	NSNumber *key = @(chatId);
	if (marked)
		[TGMarkedUnreadChatIds() addObject:key];
	else
		[TGMarkedUnreadChatIds() removeObject:key];
	NSMutableDictionary *info = client.chatsById[key];
	if ([info isKindOfClass:NSMutableDictionary.class])
		info[@"markedUnread"] = @(marked);
}

static NSCache *TGChatTitleCache(void) {
	static NSCache *titles = nil;
	if (!titles) {
		titles = [[NSCache alloc] init];
		titles.countLimit = 200;
	}
	return titles;
}

@interface TGChatListFolderWatcher : NSObject
+ (instancetype)shared;
@end

@implementation TGChatListFolderWatcher

+ (instancetype)shared {
	static TGChatListFolderWatcher *watcher = nil;
	if (!watcher) {
		watcher = [[TGChatListFolderWatcher alloc] init];
		[[TGClient shared] addObserver:watcher
							forKeyPath:@"folders"
							   options:0
							   context:NULL];
	}
	return watcher;
}

- (void)observeValueForKeyPath:(NSString *)keyPath
					  ofObject:(id)object
						change:(NSDictionary *)change
					   context:(void *)context {
	if (![keyPath isEqualToString:@"folders"])
		return;
	dispatch_async(dispatch_get_main_queue(), ^{
		[[NSNotificationCenter defaultCenter]
			postNotificationName:TGChatFoldersDidChangeNotification
						  object:nil];
	});
}

@end

@implementation TGClient (ChatList)

- (BOOL)chatListsAreLoaded {
	return self.chatListComplete;
}

#pragma mark - shared helpers

- (NSArray *)tgcl_rowsForChatIds:(NSArray *)chatIds {
	NSMutableArray *out = [NSMutableArray array];
	for (NSNumber *chatId in TGNumberArray(chatIds)) {
		NSDictionary *info = self.chatsById[chatId];
		if (info) {
			NSMutableDictionary *row = [info mutableCopy];
			if (![row[@"markedUnread"] isKindOfClass:NSNumber.class])
				row[@"markedUnread"] = @([TGMarkedUnreadChatIds() containsObject:chatId]);
			[out addObject:row];
		} else {
			[out addObject:@{@"id" : chatId, @"title" : @"", @"unread" : @(0)}];
		}
	}
	return out;
}

- (void)tgcl_chatRowsForFunction:(TDFunction *)function completion:(void (^)(NSArray *, TDError *))completion {
	[self sendFunction:function typedCompletion:^(TDChats *chats, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(nil, error);
			return;
		}
		completion([self tgcl_rowsForChatIds:chats.chatIds], nil);
	}];
}

- (NSString *)tgcl_titleForList:(TGChatListId)list {
	if (list == TGChatListMain)
		return TGStr_ChatList_Tabs_AllChats();
	if (list == TGChatListArchive)
		return TGStr_ChatListFolder_CategoryArchived();
	for (NSDictionary *folder in self.folders) {
		if (![folder isKindOfClass:NSDictionary.class])
			continue;
		if ([folder[@"id"] integerValue] == list)
			return folder[@"title"] ?: @"";
	}
	return @"";
}

#pragma mark - lists

- (void)chatsInList:(TGChatListId)list
			  limit:(NSInteger)limit
		 completion:(void (^)(NSArray *, TDError *))completion {
	if (limit <= 0)
		limit = 100;
	[self tgcl_chatRowsForFunction:[[TDGetChats alloc] initWithChatList:TGChatListToTD(list) limit:(int32_t)limit]
						completion:completion];
}

- (void)loadMoreChatsInList:(TGChatListId)list limit:(NSInteger)limit {
	if (limit <= 0)
		limit = 50;
	[self sendFunction:[[TDLoadChats alloc] initWithChatList:TGChatListToTD(list) limit:(int32_t)limit]
		typedCompletion:nil];
}

- (void)markListAsRead:(TGChatListId)list {
	[self sendFunction:[[TDReadChatList alloc] initWithChatList:TGChatListToTD(list)] typedCompletion:nil];
}

- (NSDictionary *)unreadSummaryForList:(TGChatListId)list {
	NSArray *rows = (list == TGChatListArchive) ? self.archivedChats : self.chats;
	NSInteger chats = 0, unmutedChats = 0, messages = 0, unmutedMessages = 0;
	for (NSDictionary *row in rows) {
		if (![row isKindOfClass:NSDictionary.class])
			continue;
		NSInteger unread = [row[@"unread"] integerValue];
		BOOL marked = [row[@"markedUnread"] boolValue];
		BOOL muted = [row[@"isMuted"] boolValue];
		if (unread <= 0 && !marked)
			continue;
		NSInteger contribution = TGUnreadContributionForChatRow(row);
		chats++;
		messages += contribution;
		if (!muted) {
			unmutedChats++;
			unmutedMessages += contribution;
		}
	}
	return @{@"chats" : @(chats),
		@"unmutedChats" : @(unmutedChats),
		@"messages" : @(messages),
		@"unmutedMessages" : @(unmutedMessages)};
}

- (void)setChat:(int64_t)chatId markedAsUnread:(BOOL)marked completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDToggleChatIsMarkedAsUnread alloc] initWithChatId:chatId isMarkedAsUnread:marked]
		typedCompletion:^(TDOk *result, TDError *error) {
			if (!error)
				TGSetMarkedUnread(self, chatId, marked);
			if (completion)
				completion(error);
		}];
}

- (void)clearAllDraftMessagesExcludingSecretChats:(BOOL)excludeSecretChats
									   completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDClearAllDraftMessages alloc] initWithExcludeSecretChats:excludeSecretChats]
		typedCompletion:^(TDOk *result, TDError *error) {
			if (completion)
				completion(error);
		}];
}

#pragma mark - pinning

- (void)setChat:(int64_t)chatId pinned:(BOOL)pinned inList:(TGChatListId)list completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDToggleChatIsPinned alloc] initWithChatList:TGChatListToTD(list) chatId:chatId isPinned:pinned]
		typedCompletion:^(TDOk *result, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)setPinnedChats:(NSArray *)chatIds inList:(TGChatListId)list completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDSetPinnedChats alloc] initWithChatList:TGChatListToTD(list) chatIds:TGNumberArray(chatIds)]
		typedCompletion:^(TDOk *result, TDError *error) {
			if (completion)
				completion(error);
		}];
}

#pragma mark - membership of lists

- (void)addChat:(int64_t)chatId toList:(TGChatListId)list completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDAddChatToList alloc] initWithChatId:chatId chatList:TGChatListToTD(list)]
		typedCompletion:^(TDOk *result, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)listsToAddChat:(int64_t)chatId completion:(void (^)(NSArray *, TDError *))completion {
	[self sendFunction:[[TDGetChatListsToAddChat alloc] initWithChatId:chatId]
		typedCompletion:^(TDChatLists *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			NSMutableArray *out = [NSMutableArray array];
			for (TDChatList *list in result.chatLists) {
				TGChatListId listId = TGChatListIdFromTD(list);
				[out addObject:@{@"list" : @(listId),
					@"title" : [self tgcl_titleForList:listId]}];
			}
			completion(out, nil);
		}];
}

#pragma mark - folders

- (void)folderWithId:(NSInteger)folderId completion:(void (^)(NSDictionary *, TDError *))completion {
	[self sendFunction:[[TDGetChatFolder alloc] initWithChatFolderId:(int32_t)folderId]
		typedCompletion:^(TDChatFolder *folder, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(TGChatFolderRow(folder, @(folderId)), nil);
		}];
}

- (void)toggleFolderTagsEnabled:(BOOL)enabled completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDToggleChatFolderTags alloc] initWithAreTagsEnabled:enabled]
		typedCompletion:^(TDOk *result, TDError *error) {
			if (!error)
				self.folderTagsEnabled = enabled;
			if (completion)
				completion(error);
		}];
}

- (void)refreshFolderTagDefinitions {
	NSMutableSet *validIds = [NSMutableSet set];
	for (NSDictionary *summary in self.folders) {
		if (![summary isKindOfClass:NSDictionary.class])
			continue;
		NSNumber *folderId = summary[@"id"];
		if (![folderId isKindOfClass:NSNumber.class])
			continue;
		[validIds addObject:folderId];

		[self folderWithId:folderId.integerValue completion:^(NSDictionary *definition, TDError *error) {
			if (error) {
				NSLog(@"TGClient: folder %@ definition failed: %@", folderId, error.message);
				return;
			}
			self.folderDefinitionsById[folderId] = definition;
			[self rebuildChats];
		}];
	}
	for (NSNumber *key in [self.folderDefinitionsById.allKeys copy])
		if (![validIds containsObject:key])
			[self.folderDefinitionsById removeObjectForKey:key];
}

- (BOOL)tgcl_chat:(NSDictionary *)chat matchesFolderDefinition:(NSDictionary *)folder
					 chatId:(int64_t)chatId {
	NSNumber *cid = @(chatId);
	NSArray *excluded = folder[@"excludedChatIds"];
	if ([excluded isKindOfClass:NSArray.class] && [excluded containsObject:cid])
		return NO;

	NSArray *included = folder[@"includedChatIds"];
	NSArray *pinned = folder[@"pinnedChatIds"];
	if (([included isKindOfClass:NSArray.class] && [included containsObject:cid]) ||
		([pinned isKindOfClass:NSArray.class] && [pinned containsObject:cid]))
		return YES;

	BOOL isChannel = [chat[@"isChannel"] boolValue];
	BOOL isGroup = [chat[@"isGroup"] boolValue] && !isChannel;
	BOOL isPrivate = [chat[@"isPrivate"] boolValue];
	BOOL isSecret = !isChannel && !isGroup && !isPrivate;

	int64_t peerUserId = isPrivate ? chatId : (isSecret ? [self secretChatUserIdForChat:chatId] : 0);
	NSDictionary *peerUser = peerUserId ? self.userRecordsById[@(peerUserId)] : nil;
	BOOL peerIsBot = [peerUser[@"type"][@"@type"] isEqualToString:@"userTypeBot"];
	BOOL peerIsContact = [peerUser[@"is_contact"] boolValue];

	BOOL matchesKind = ([folder[@"includeGroups"] boolValue] && isGroup) ||
		([folder[@"includeChannels"] boolValue] && isChannel) ||
		(peerUser != nil && peerIsBot && [folder[@"includeBots"] boolValue]) ||
		(peerUser != nil && !peerIsBot && peerIsContact && [folder[@"includeContacts"] boolValue]) ||
		(peerUser != nil && !peerIsBot && !peerIsContact && [folder[@"includeNonContacts"] boolValue]);
	if (!matchesKind)
		return NO;

	return TGChatFolderExclusionAllowsChat(folder, chat);
}

- (NSDictionary *)primaryFolderTagForChatId:(int64_t)chatId {
	if (!self.folderTagsEnabled)
		return nil;
	NSDictionary *chat = self.chatsById[@(chatId)];
	if (![chat isKindOfClass:NSDictionary.class])
		return nil;

	for (NSDictionary *summary in self.folders) {
		if (![summary isKindOfClass:NSDictionary.class])
			continue;
		NSNumber *folderId = summary[@"id"];
		NSDictionary *definition = self.folderDefinitionsById[folderId];
		if (![definition isKindOfClass:NSDictionary.class])
			continue;
		NSInteger colourId = [definition[@"colorId"] integerValue];
		if (colourId < 0 || colourId > 6)
			continue;
		if ([self tgcl_chat:chat matchesFolderDefinition:definition chatId:chatId])
			return @{@"title" : definition[@"title"] ?: @"", @"colorId" : @(colourId)};
	}
	return nil;
}

- (void)saveFolder:(NSDictionary *)folder completion:(void (^)(NSInteger, TDError *))completion {
	NSNumber *existing = [folder isKindOfClass:NSDictionary.class] ? folder[@"id"] : nil;
	TDFunction *request;
	if ([existing isKindOfClass:NSNumber.class] && [existing integerValue] != 0)
		request = [[TDEditChatFolder alloc] initWithChatFolderId:[existing intValue] folder:TGCLChatFolderFromRow(folder)];
	else
		request = [[TDCreateChatFolder alloc] initWithFolder:TGCLChatFolderFromRow(folder)];
	[self sendFunction:request typedCompletion:^(TDChatFolderInfo *info, TDError *error) {
		if (!completion)
			return;
		if (error) {
			completion(0, error);
			return;
		}
		completion(info.identifier, nil);
	}];
}

- (void)deleteFolder:(NSInteger)folderId
		leavingChats:(NSArray *)chatIds
		  completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDDeleteChatFolder alloc] initWithChatFolderId:(int32_t)folderId
														  leaveChatIds:TGNumberArray(chatIds)]
		typedCompletion:^(TDOk *result, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)chatsToLeaveWhenDeletingFolder:(NSInteger)folderId completion:(void (^)(NSArray *, TDError *))completion {
	[self tgcl_chatRowsForFunction:[[TDGetChatFolderChatsToLeave alloc] initWithChatFolderId:(int32_t)folderId]
						completion:completion];
}

- (void)chatCountForFolder:(NSDictionary *)folder completion:(void (^)(NSInteger, TDError *))completion {
	[self sendFunction:[[TDGetChatFolderChatCount alloc] initWithFolder:TGCLChatFolderFromRow(folder)]
		typedCompletion:^(TDCount *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(0, error);
				return;
			}
			completion(result.count, nil);
		}];
}

- (void)defaultIconNameForFolder:(NSDictionary *)folder completion:(void (^)(NSString *, TDError *))completion {
	[self sendFunction:[[TDGetChatFolderDefaultIconName alloc] initWithFolder:TGCLChatFolderFromRow(folder)]
		typedCompletion:^(TDChatFolderIcon *icon, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(icon.name, nil);
		}];
}

- (NSArray *)folderIconNames {
	return @[ @"All", @"Unread", @"Unmuted", @"Bots", @"Channels", @"Groups",
		@"Private", @"Custom", @"Setup", @"Cat", @"Crown", @"Favorite",
		@"Flower", @"Game", @"Home", @"Love", @"Mask", @"Party",
		@"Sport", @"Study", @"Trade", @"Travel", @"Work", @"Airplane",
		@"Book", @"Light", @"Like", @"Money", @"Note", @"Palette" ];
}

- (void)reorderFolders:(NSArray *)folderIds
	   mainListPosition:(NSInteger)position
			 completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDReorderChatFolders alloc] initWithChatFolderIds:TGNumberArray(folderIds)
												  mainChatListPosition:(int32_t)position]
		typedCompletion:^(TDOk *result, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)recommendedFoldersWithCompletion:(void (^)(NSArray *, TDError *))completion {
	[self sendFunction:[[TDGetRecommendedChatFolders alloc] init]
		typedCompletion:^(TDRecommendedChatFolders *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			NSMutableArray *out = [NSMutableArray array];
			for (TDRecommendedChatFolder *entry in result.chatFolders) {
				if (!entry.folder) {
					completion(nil, TGCLFailure(@"a recommended chat folder came without its folder"));
					return;
				}
				NSDictionary *folder = TGChatFolderRow(entry.folder, nil);
				[out addObject:@{@"title" : folder[@"title"],
					@"icon" : folder[@"icon"],
					@"description" : entry.descriptionValue,
					@"folder" : folder}];
			}
			completion(out, nil);
		}];
}

#pragma mark - shared folders

- (void)inviteLinksForFolder:(NSInteger)folderId completion:(void (^)(NSArray *, TDError *))completion {
	[self sendFunction:[[TDGetChatFolderInviteLinks alloc] initWithChatFolderId:(int32_t)folderId]
		typedCompletion:^(TDChatFolderInviteLinks *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			NSMutableArray *out = [NSMutableArray array];
			for (TDChatFolderInviteLink *link in result.inviteLinks)
				[out addObject:TGChatFolderInviteLinkRow(link)];
			completion(out, nil);
		}];
}

- (void)shareableChatsInFolder:(NSInteger)folderId completion:(void (^)(NSArray *, TDError *))completion {
	[self tgcl_chatRowsForFunction:[[TDGetChatsForChatFolderInviteLink alloc] initWithChatFolderId:(int32_t)folderId]
						completion:completion];
}

- (void)createInviteLinkForFolder:(NSInteger)folderId
							 name:(NSString *)name
						  chatIds:(NSArray *)chatIds
					   completion:(void (^)(NSDictionary *, TDError *))completion {
	[self sendFunction:[[TDCreateChatFolderInviteLink alloc] initWithChatFolderId:(int32_t)folderId
																		   name:name ?: @""
																		chatIds:TGNumberArray(chatIds)]
		typedCompletion:^(TDChatFolderInviteLink *link, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(TGChatFolderInviteLinkRow(link), nil);
		}];
}

- (void)editInviteLink:(NSString *)link
			 forFolder:(NSInteger)folderId
				  name:(NSString *)name
			   chatIds:(NSArray *)chatIds
			completion:(void (^)(NSDictionary *, TDError *))completion {
	if (link.length == 0) {
		if (completion)
			completion(nil, TGCLFailure(@"the invite link is empty"));
		return;
	}
	[self sendFunction:[[TDEditChatFolderInviteLink alloc] initWithChatFolderId:(int32_t)folderId
																	 inviteLink:link
																		   name:name ?: @""
																		chatIds:TGNumberArray(chatIds)]
		typedCompletion:^(TDChatFolderInviteLink *updated, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(TGChatFolderInviteLinkRow(updated), nil);
		}];
}

- (void)deleteInviteLink:(NSString *)link
			   forFolder:(NSInteger)folderId
			  completion:(void (^)(TDError *))completion {
	if (link.length == 0) {
		if (completion)
			completion(TGCLFailure(@"the invite link is empty"));
		return;
	}
	[self sendFunction:[[TDDeleteChatFolderInviteLink alloc] initWithChatFolderId:(int32_t)folderId
																	   inviteLink:link]
		typedCompletion:^(TDOk *result, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)checkFolderInviteLink:(NSString *)link completion:(void (^)(NSDictionary *, TDError *))completion {
	if (link.length == 0) {
		if (completion)
			completion(nil, TGCLFailure(@"the invite link is empty"));
		return;
	}
	[self sendFunction:[[TDCheckChatFolderInviteLink alloc] initWithInviteLink:link]
		typedCompletion:^(TDChatFolderInviteLinkInfo *info, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			if (!info.chatFolderInfo) {
				completion(nil, TGCLFailure(@"the invite link came without its folder"));
				return;
			}
			completion(TGChatFolderInviteLinkInfoRow(info), nil);
		}];
}

- (void)chatFolderInviteLinkFromDeepLink:(NSString *)urlString
							  completion:(void (^)(NSString *, TDError *))completion {
	if (urlString.length == 0) {
		if (completion)
			completion(nil, TGCLFailure(@"the link is empty"));
		return;
	}
	[self sendFunction:[[TDGetInternalLinkType alloc] initWithLink:urlString]
		typedCompletion:^(TDInternalLinkType *type, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			if (type.kind != TDInternalLinkTypeKindInternalLinkTypeChatFolderInvite) {
				completion(nil, TGCLFailure(@"the link is not a chat folder invite"));
				return;
			}
			completion(((TDInternalLinkTypeChatFolderInvite *)type).inviteLink, nil);
		}];
}

- (void)joinFolderByInviteLink:(NSString *)link
					   chatIds:(NSArray *)chatIds
					completion:(void (^)(TDError *))completion {
	if (link.length == 0) {
		if (completion)
			completion(TGCLFailure(@"the invite link is empty"));
		return;
	}
	[self sendFunction:[[TDAddChatFolderByInviteLink alloc] initWithInviteLink:link
																	   chatIds:TGNumberArray(chatIds)]
		typedCompletion:^(TDOk *result, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (void)newChatsInFolder:(NSInteger)folderId completion:(void (^)(NSArray *, TDError *))completion {
	[self tgcl_chatRowsForFunction:[[TDGetChatFolderNewChats alloc] initWithChatFolderId:(int32_t)folderId]
						completion:completion];
}

- (void)addNewChats:(NSArray *)chatIds
		   toFolder:(NSInteger)folderId
		 completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDProcessChatFolderNewChats alloc] initWithChatFolderId:(int32_t)folderId
																	addedChatIds:TGNumberArray(chatIds)]
		typedCompletion:^(TDOk *result, TDError *error) {
			if (completion)
				completion(error);
		}];
}

#pragma mark - archive settings

- (void)archiveSettingsWithCompletion:(void (^)(NSDictionary *, TDError *))completion {
	[self sendFunction:[[TDGetArchiveChatListSettings alloc] init]
		typedCompletion:^(TDArchiveChatListSettings *settings, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(@{@"archiveUnknownSenders" : @(settings.archiveAndMuteNewChatsFromUnknownUsers),
				@"keepUnmutedArchived" : @(settings.keepUnmutedChatsArchived),
				@"keepFoldersArchived" : @(settings.keepChatsFromFoldersArchived)}, nil);
		}];
}

#pragma mark - search and recents

- (void)topChatsWithCompletion:(void (^)(NSArray *, TDError *))completion {
	[self tgcl_chatRowsForFunction:[[TDGetTopChats alloc] initWithCategory:[[TDTopChatCategoryUsers alloc] init]
																	 limit:20]
						completion:completion];
}

- (void)removeTopChat:(int64_t)chatId {
	[self sendFunction:[[TDRemoveTopChat alloc] initWithCategory:[[TDTopChatCategoryUsers alloc] init]
														  chatId:chatId]
		typedCompletion:nil];
}

- (void)addRecentlyFoundChat:(int64_t)chatId {
	[self sendFunction:[[TDAddRecentlyFoundChat alloc] initWithChatId:chatId] typedCompletion:nil];
}

- (void)removeRecentlyFoundChat:(int64_t)chatId {
	[self sendFunction:[[TDRemoveRecentlyFoundChat alloc] initWithChatId:chatId] typedCompletion:nil];
}

- (void)clearRecentlyFoundChats {
	[self sendFunction:[[TDClearRecentlyFoundChats alloc] init] typedCompletion:nil];
}

#pragma mark - row rendering

- (void)rowDetailForChat:(int64_t)chatId completion:(void (^)(NSDictionary *, TDError *))completion {
	[self sendFunction:[[TDGetChat alloc] initWithChatId:chatId]
		typedCompletion:^(TDChat *chat, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(TGChatListDetailRow(chat), nil);
		}];
}

#pragma mark - per-chat read state

- (void)markChatAsRead:(int64_t)chatId completion:(void (^)(TDError *))completion {
	[self sendFunction:[[TDGetChat alloc] initWithChatId:chatId]
		typedCompletion:^(TDChat *chat, TDError *error) {
			if (error) {
				if (completion)
					completion(error);
				return;
			}
			int64_t lastMessageId = chat.lastMessage.identifier;
			if (lastMessageId == 0)
				lastMessageId = chat.lastReadInboxMessageId;

			void (^finish)(TDError *) = ^(TDError *failure) {
				if (!failure) {
					if (chat.isMarkedAsUnread)
						[self setChat:chatId markedAsUnread:NO completion:nil];
					else
						[TGMarkedUnreadChatIds() removeObject:@(chatId)];

					NSMutableDictionary *info = self.chatsById[@(chatId)];
					if ([info isKindOfClass:NSMutableDictionary.class]) {
						info[@"unread"] = @(0);
						info[@"markedUnread"] = @(NO);
						if (lastMessageId != 0)
							info[@"lastReadInboxId"] = @(lastMessageId);
					}
				}
				if (completion)
					completion(failure);
			};

			if (lastMessageId == 0) {
				finish(nil);
				return;
			}
			[self sendFunction:[[TDViewMessages alloc] initWithChatId:chatId
														  messageIds:@[ @(lastMessageId) ]
															  source:[[TDMessageSourceChatList alloc] init]
														   forceRead:YES]
				typedCompletion:^(TDOk *result, TDError *viewError) {
					finish(viewError);
				}];
		}];
}

- (void)markChatAsRead:(int64_t)chatId {
	[self markChatAsRead:chatId completion:nil];
}

- (BOOL)isChatMarkedAsUnread:(int64_t)chatId {
	NSDictionary *info = self.chatsById[@(chatId)];
	if ([info[@"markedUnread"] isKindOfClass:NSNumber.class])
		return [info[@"markedUnread"] boolValue];
	return [TGMarkedUnreadChatIds() containsObject:@(chatId)];
}

- (void)chatMarkedAsUnread:(int64_t)chatId completion:(void (^)(BOOL, TDError *))completion {
	[self sendFunction:[[TDGetChat alloc] initWithChatId:chatId]
		typedCompletion:^(TDChat *chat, TDError *error) {
			if (error) {
				if (completion)
					completion(NO, error);
				return;
			}
			BOOL marked = chat.isMarkedAsUnread;
			TGSetMarkedUnread(self, chatId, marked);
			if (completion)
				completion(marked, nil);
		}];
}

#pragma mark - chat titles

- (NSString *)cachedTitleForChatId:(int64_t)chatId {
	NSNumber *key = @(chatId);
	NSDictionary *info = self.chatsById[key];
	if ([info[@"title"] isKindOfClass:NSString.class] && [info[@"title"] length] > 0)
		return info[@"title"];
	for (NSDictionary *row in self.chats) {
		if ([row isKindOfClass:NSDictionary.class] &&
			[row[@"id"] longLongValue] == chatId &&
			[row[@"title"] isKindOfClass:NSString.class])
			return row[@"title"];
	}
	for (NSDictionary *row in self.archivedChats) {
		if ([row isKindOfClass:NSDictionary.class] &&
			[row[@"id"] longLongValue] == chatId &&
			[row[@"title"] isKindOfClass:NSString.class])
			return row[@"title"];
	}
	NSString *remembered = [TGChatTitleCache() objectForKey:key];
	return [remembered isKindOfClass:NSString.class] ? remembered : nil;
}

- (void)titleForChatId:(int64_t)chatId completion:(void (^)(NSString *, TDError *))completion {
	NSString *known = [self cachedTitleForChatId:chatId];
	if (known.length > 0) {
		if (completion)
			completion(known, nil);
		return;
	}
	[self sendFunction:[[TDGetChat alloc] initWithChatId:chatId]
		typedCompletion:^(TDChat *chat, TDError *error) {
			if (!error && chat.title.length > 0)
				[TGChatTitleCache() setObject:chat.title forKey:@(chatId)];
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(chat.title, nil);
		}];
}

- (void)titlesForChatIds:(NSArray *)chatIds completion:(void (^)(NSDictionary *, TDError *))completion {
	NSArray *ids = TGNumberArray(chatIds);
	NSMutableDictionary *out = [NSMutableDictionary dictionary];
	NSMutableArray *pending = [NSMutableArray array];
	for (NSNumber *chatId in ids) {
		NSString *known = [self cachedTitleForChatId:[chatId longLongValue]];
		if (known.length > 0)
			out[chatId] = known;
		else
			[pending addObject:chatId];
	}
	if (!pending.count) {
		if (completion)
			completion(out, nil);
		return;
	}
	__block NSInteger remaining = (NSInteger)pending.count;
	__block TDError *firstError = nil;
	for (NSNumber *chatId in pending) {
		[self titleForChatId:[chatId longLongValue] completion:^(NSString *title, TDError *error) {
			if (error) {
				if (!firstError)
					firstError = error;
			} else if (title.length > 0) {
				out[chatId] = title;
			}
			remaining--;
			if (remaining <= 0 && completion)
				completion(firstError ? nil : out, firstError);
		}];
	}
}

#pragma mark - account switch

- (void)resetChatListCachesForAccountSwitch {
	[TGMarkedUnreadChatIds() removeAllObjects];
	[TGChatTitleCache() removeAllObjects];
}

#pragma mark - folder change notification

- (void)beginObservingFolderChanges {
	[TGChatListFolderWatcher shared];
}

- (NSString *)symbolForFolderIconName:(NSString *)iconName {
	static NSDictionary *symbols = nil;
	if (!symbols) {
		symbols = @{@"All" : @"\U0001F4AC", @"Unread" : @"\U0001F535", @"Unmuted" : @"\U0001F514", @"Bots" : @"\U0001F916", @"Channels" : @"\U0001F4E2", @"Groups" : @"\U0001F465", @"Private" : @"\U0001F464", @"Custom" : @"⚙", @"Setup" : @"⚙", @"Cat" : @"\U0001F431", @"Crown" : @"\U0001F451", @"Favorite" : @"⭐", @"Flower" : @"\U0001F337", @"Game" : @"\U0001F3AE", @"Home" : @"\U0001F3E0", @"Love" : @"❤", @"Mask" : @"\U0001F3AD", @"Party" : @"\U0001F389", @"Sport" : @"⚽", @"Study" : @"\U0001F393", @"Trade" : @"\U0001F4C8", @"Travel" : @"✈", @"Work" : @"\U0001F4BC", @"Airplane" : @"✈", @"Book" : @"\U0001F4D6", @"Light" : @"\U0001F4A1", @"Like" : @"\U0001F44D", @"Money" : @"\U0001F4B0", @"Note" : @"\U0001F4DD", @"Palette" : @"\U0001F3A8"};
	}
	NSString *symbol = nil;
	if ([iconName isKindOfClass:NSString.class])
		symbol = symbols[iconName];
	return symbol ?: @"\U0001F4C1";
}

@end
