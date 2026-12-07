#import "TGChatDerivation.h"
#import "TGNotificationCatalog.h"
#import "TGClient+ChatStore.h"
#import "TGClient+ChatState.h"
#import "TGClient+ChatList.h"
#import "TGClient+Private.h"
#import "TGClient+SecretChats.h"
#import "TGClient+TypedAnswer.h"
#import "TGClient+TDSenders.h"
#import "TGFlattenChatList.h"
#import "TGFolderSummaries.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TDLib.h"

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

NSString *const TGChatFoldersDidChangeNotification = @"TGChatFoldersDidChangeNotification";
NSString *const TGUnreadMessageCountDidChangeNotification = @"TGUnreadMessageCountDidChangeNotification";
NSString *const TGUnreadChatCountDidChangeNotification = @"TGUnreadChatCountDidChangeNotification";

static void TGSetMarkedUnread(TGClient *client, int64_t chatId, BOOL marked) {
	[client replaceChatId:chatId with:^TDChat *(TDChat *chat) { return [chat withIsMarkedAsUnread:marked]; }];
	[client rebuildChats];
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
		[TGChatFoldersDidChange postObject:nil];
	});
}

@end

@implementation TGClient (ChatList)

- (BOOL)chatListsAreLoaded {
	return self.chatListComplete;
}

#pragma mark - shared helpers

- (NSArray<TDChat *> *)tgcl_chatsForIds:(NSArray *)chatIds {
	NSMutableArray *out = [NSMutableArray array];
	for (NSNumber *chatId in TGNumberArray(chatIds)) {
		TDChat *chat = self.chatsById[chatId];
		if (chat)
			[out addObject:chat];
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
		completion([self tgcl_chatsForIds:chats.chatIds], nil);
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

- (void)markListAsRead:(TGChatListId)list completion:(void (^_Nullable)(TDError *_Nullable error))completion {
	[self sendFunction:[[TDReadChatList alloc] initWithChatList:TGChatListToTD(list)]
		typedCompletion:^(__unused TDOk *result, TDError *error) {
			if (completion)
				completion(error);
		}];
}

- (NSDictionary *)unreadSummaryForList:(TGChatListId)list {
	NSArray<TDChat *> *chats = (list == TGChatListArchive) ? self.archivedChats : self.chats;
	NSInteger chatCount = 0, unmutedChats = 0, messages = 0, unmutedMessages = 0;
	for (TDChat *chat in chats) {
		NSInteger unread = chat.unreadCount;
		BOOL marked = chat.isMarkedAsUnread;
		BOOL muted = [self effectiveMutedForChat:chat];
		if (unread <= 0 && !marked)
			continue;
		NSInteger contribution = TGChatUnreadContribution(chat);
		chatCount++;
		messages += contribution;
		if (!muted) {
			unmutedChats++;
			unmutedMessages += contribution;
		}
	}
	return @{@"chats" : @(chatCount),
		@"unmutedChats" : @(unmutedChats),
		@"messages" : @(messages),
		@"unmutedMessages" : @(unmutedMessages)};
}

- (NSInteger)unreadBadgeCountForChats:(NSArray<TDChat *> *)chats countsChats:(BOOL)countsChats includesMuted:(BOOL)includesMuted {
	return TGChatUnreadBadgeCount(chats, countsChats, includesMuted, ^BOOL(TDChat *chat) {
		return [self effectiveMutedForChat:chat];
	});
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
				TGChatListId listId = 0;
					if (!TGChatListIdFromTD(list, &listId)) {
						completion(nil, [[TDError alloc] initWithCode:500 message:TGStr_Login_UnknownError()]);
						return;
					}
				[out addObject:@{@"list" : @(listId),
					@"title" : [self tgcl_titleForList:listId]}];
			}
			completion(out, nil);
		}];
}

#pragma mark - folders

- (void)folderWithId:(NSInteger)folderId completion:(void (^)(TDChatFolder *, TDError *))completion {
	[self sendFunction:[[TDGetChatFolder alloc] initWithChatFolderId:(int32_t)folderId]
		typedCompletion:^(TDChatFolder *folder, TDError *error) {
			if (completion)
				completion(folder, error);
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

		[self folderWithId:folderId.integerValue completion:^(TDChatFolder *definition, TDError *error) {
			if (error) {
				NSLog(@"TGClient: folder %@ definition failed: %@", folderId, error.message);
				if (error.code == 404) {
					// A late answer for a folder that left the list must not rewrite the cache.
					NSArray *current = self.folders;
					if (!current)
						return;
					NSArray *remaining = TGFolderSummariesRemovingId(current, folderId);
					if (remaining == current)
						return;
					self.folders = remaining;
					[self.folderDefinitionsById removeObjectForKey:folderId];
					[self saveCachedFolders];
					[self rebuildChats];
				}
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

- (BOOL)tgcl_chat:(TDChat *)chat matchesFolderDefinition:(TDChatFolder *)folder
					 chatId:(int64_t)chatId {
	NSNumber *cid = @(chatId);
	if ([folder.excludedChatIds containsObject:cid])
		return NO;

	if ([folder.includedChatIds containsObject:cid] || [folder.pinnedChatIds containsObject:cid])
		return YES;

	BOOL isChannel = TGChatIsChannel(chat);
	BOOL isGroup = TGChatIsGroup(chat) && !isChannel;
	BOOL isPrivate = TGChatIsPrivate(chat);
	BOOL isSecret = !isChannel && !isGroup && !isPrivate;

	int64_t peerUserId = isPrivate ? chatId : (isSecret ? [self secretChatUserIdForChat:chatId] : 0);
	TDUser *peerUser = peerUserId ? self.userRecordsById[@(peerUserId)] : nil;
	BOOL peerIsBot = peerUser.type.kind == TDUserTypeKindUserTypeBot;
	BOOL peerIsContact = peerUser.isContact;

	BOOL matchesKind = (folder.includeGroups && isGroup) ||
		(folder.includeChannels && isChannel) ||
		(peerUser != nil && peerIsBot && folder.includeBots) ||
		(peerUser != nil && !peerIsBot && peerIsContact && folder.includeContacts) ||
		(peerUser != nil && !peerIsBot && !peerIsContact && folder.includeNonContacts);
	if (!matchesKind)
		return NO;

	return TGChatFolderExclusionAllows(folder, chat, [self effectiveMutedForChat:chat]);
}

- (NSDictionary *)primaryFolderTagForChatId:(int64_t)chatId {
	if (!self.folderTagsEnabled)
		return nil;
	TDChat *chat = [self chatForId:chatId];
	if (!chat)
		return nil;

	for (NSDictionary *summary in self.folders) {
		if (![summary isKindOfClass:NSDictionary.class])
			continue;
		NSNumber *folderId = summary[@"id"];
		TDChatFolder *definition = self.folderDefinitionsById[folderId];
		if (!definition)
			continue;
		NSInteger colourId = definition.colorId;
		if (colourId < 0 || colourId > 6)
			continue;
		if ([self tgcl_chat:chat matchesFolderDefinition:definition chatId:chatId])
			return @{@"title" : definition.name.text.text ?: @"", @"colorId" : @(colourId)};
	}
	return nil;
}

- (void)saveFolder:(TDChatFolder *)folder folderId:(NSInteger)folderId completion:(void (^)(NSInteger, TDError *))completion {
	TDFunction *request = folderId
		? [[TDEditChatFolder alloc] initWithChatFolderId:(int32_t)folderId folder:folder]
		: [[TDCreateChatFolder alloc] initWithFolder:folder];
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

- (void)chatCountForFolder:(TDChatFolder *)folder completion:(void (^)(NSInteger, TDError *))completion {
	[self sendFunction:[[TDGetChatFolderChatCount alloc] initWithFolder:folder]
		typedCompletion:^(TDCount *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(0, error);
				return;
			}
			completion(result.countValue, nil);
		}];
}

- (void)defaultIconNameForFolder:(TDChatFolder *)folder completion:(void (^)(NSString *, TDError *))completion {
	[self sendFunction:[[TDGetChatFolderDefaultIconName alloc] initWithFolder:folder]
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
				[out addObject:entry];
			}
			completion(out, nil);
		}];
}

#pragma mark - shared folders

- (void)inviteLinksForFolder:(NSInteger)folderId completion:(void (^)(NSArray<TDChatFolderInviteLink *> *, TDError *))completion {
	[self sendFunction:[[TDGetChatFolderInviteLinks alloc] initWithChatFolderId:(int32_t)folderId]
		typedCompletion:^(TDChatFolderInviteLinks *result, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(result.inviteLinks, nil);
		}];
}

- (void)shareableChatsInFolder:(NSInteger)folderId completion:(void (^)(NSArray *, TDError *))completion {
	[self tgcl_chatRowsForFunction:[[TDGetChatsForChatFolderInviteLink alloc] initWithChatFolderId:(int32_t)folderId]
						completion:completion];
}

- (void)createInviteLinkForFolder:(NSInteger)folderId
							 name:(NSString *)name
						  chatIds:(NSArray *)chatIds
					   completion:(void (^)(TDChatFolderInviteLink *, TDError *))completion {
	[self sendFunction:[[TDCreateChatFolderInviteLink alloc] initWithChatFolderId:(int32_t)folderId
																			 name:name
																		  chatIds:TGNumberArray(chatIds)]
		typedCompletion:^(TDChatFolderInviteLink *link, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(link, nil);
		}];
}

- (void)editInviteLink:(NSString *)link
			 forFolder:(NSInteger)folderId
				  name:(NSString *)name
			   chatIds:(NSArray *)chatIds
			completion:(void (^)(TDChatFolderInviteLink *, TDError *))completion {
	if (link.length == 0) {
		if (completion)
			completion(nil, TGCLFailure(@"the invite link is empty"));
		return;
	}
	[self sendFunction:[[TDEditChatFolderInviteLink alloc] initWithChatFolderId:(int32_t)folderId
																	 inviteLink:link
																		   name:name
																		chatIds:TGNumberArray(chatIds)]
		typedCompletion:^(TDChatFolderInviteLink *updated, TDError *error) {
			if (!completion)
				return;
			if (error) {
				completion(nil, error);
				return;
			}
			completion(updated, nil);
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

- (void)checkFolderInviteLink:(NSString *)link completion:(void (^)(TDChatFolderInviteLinkInfo *, TDError *))completion {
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
			completion(info, nil);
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
				@"keepFoldersArchived" : @(settings.keepChatsFromFoldersArchived)},
				nil);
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

					[self replaceChatId:chatId with:^TDChat *(TDChat *current) {
						TDChat *next = [[current withUnreadCount:0] withIsMarkedAsUnread:NO];
						return lastMessageId ? [next withLastReadInboxMessageId:lastMessageId] : next;
					}];
					[self rebuildChats];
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
	return [self chatForId:chatId].isMarkedAsUnread;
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
	NSString *title = [self chatForId:chatId].title;
	if (title.length > 0)
		return title;
	NSString *remembered = [TGChatTitleCache() objectForKey:@(chatId)];
	return [remembered isKindOfClass:NSString.class] ? remembered : nil;
}

- (void)setCachedTitle:(NSString *)title forChatId:(int64_t)chatId {
	[TGChatTitleCache() setObject:title forKey:@(chatId)];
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
