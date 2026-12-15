#import "TGClient.h"
#import "TGClient+TDSenders.h"
#import "TGChatListId.h"

@class TGUnreadSummary;
@class TGChatListChoice;

NS_ASSUME_NONNULL_BEGIN

@class TDChat;
@class TDChatFolder;
@class TDChatFolderInviteLink;
@class TDChatFolderInviteLinkInfo;
@class TDError;

extern NSString *const TGChatFoldersDidChangeNotification;
extern NSString *const TGUnreadMessageCountDidChangeNotification;
extern NSString *const TGUnreadChatCountDidChangeNotification;

@interface TGClient (ChatList)

- (BOOL)chatListsAreLoaded;

#pragma mark - lists

- (void)chatsInList:(TGChatListId)list
			  limit:(NSInteger)limit
		 completion:(void (^_Nullable)(NSArray *_Nullable chats, TDError *_Nullable error))completion;

- (void)loadMoreChatsInList:(TGChatListId)list limit:(NSInteger)limit;

- (void)loadMoreChatsInList:(TGChatListId)list limit:(NSInteger)limit completion:(void (^_Nullable)(TDError *_Nullable error))completion;

- (void)markListAsRead:(TGChatListId)list completion:(void (^_Nullable)(TDError *_Nullable error))completion;

- (TGUnreadSummary *)unreadSummaryForList:(TGChatListId)list;
- (NSInteger)unreadBadgeCountForChats:(NSArray<TDChat *> *)chats countsChats:(BOOL)countsChats includesMuted:(BOOL)includesMuted;

- (void)setChat:(int64_t)chatId markedAsUnread:(BOOL)marked completion:(void (^_Nullable)(TDError *_Nullable error))completion;

- (void)markChatAsRead:(int64_t)chatId completion:(void (^_Nullable)(TDError *_Nullable error))completion;
- (void)markChatAsRead:(int64_t)chatId;

- (BOOL)isChatMarkedAsUnread:(int64_t)chatId;

- (void)chatMarkedAsUnread:(int64_t)chatId completion:(void (^_Nullable)(BOOL marked, TDError *_Nullable error))completion;

#pragma mark - pinning

- (void)setChat:(int64_t)chatId pinned:(BOOL)pinned inList:(TGChatListId)list completion:(void (^_Nullable)(TDError *_Nullable error))completion;

- (void)setPinnedChats:(NSArray *)chatIds inList:(TGChatListId)list completion:(void (^_Nullable)(TDError *_Nullable error))completion;

#pragma mark - membership of lists

- (void)addChat:(int64_t)chatId toList:(TGChatListId)list completion:(void (^_Nullable)(TDError *_Nullable error))completion;

- (void)listsToAddChat:(int64_t)chatId completion:(void (^_Nullable)(NSArray<TGChatListChoice *> *_Nullable lists, TDError *_Nullable error))completion;

#pragma mark - folders

- (void)folderWithId:(NSInteger)folderId completion:(void (^_Nullable)(TDChatFolder *_Nullable folder, TDError *_Nullable error))completion;

- (void)saveFolder:(TDChatFolder *)folder folderId:(NSInteger)folderId completion:(void (^_Nullable)(NSInteger folderId, TDError *_Nullable error))completion;

- (void)deleteFolder:(NSInteger)folderId
		leavingChats:(NSArray *)chatIds
		  completion:(void (^_Nullable)(TDError *_Nullable error))completion;

- (void)chatsToLeaveWhenDeletingFolder:(NSInteger)folderId completion:(void (^_Nullable)(NSArray *_Nullable chats, TDError *_Nullable error))completion;

- (void)chatCountForFolder:(TDChatFolder *)folder completion:(void (^_Nullable)(NSInteger count, TDError *_Nullable error))completion;

- (void)defaultIconNameForFolder:(TDChatFolder *)folder completion:(void (^_Nullable)(NSString *_Nullable iconName, TDError *_Nullable error))completion;

- (NSArray *)folderIconNames;

- (NSString *)symbolForFolderIconName:(NSString *)iconName;

- (void)beginObservingFolderChanges;

- (void)reorderFolders:(NSArray *)folderIds
	  mainListPosition:(NSInteger)position
			completion:(void (^_Nullable)(TDError *_Nullable error))completion;

- (void)recommendedFoldersWithCompletion:(void (^_Nullable)(NSArray *_Nullable folders, TDError *_Nullable error))completion;

- (void)clearAllDraftMessagesExcludingSecretChats:(BOOL)excludeSecretChats
									   completion:(void (^_Nullable)(TDError *_Nullable error))completion;

- (void)toggleFolderTagsEnabled:(BOOL)enabled completion:(void (^_Nullable)(TDError *_Nullable error))completion;

- (void)refreshFolderTagDefinitions;

- (NSDictionary *)primaryFolderTagForChatId:(int64_t)chatId;

#pragma mark - shared folders

- (void)inviteLinksForFolder:(NSInteger)folderId completion:(void (^_Nullable)(NSArray<TDChatFolderInviteLink *> *_Nullable links, TDError *_Nullable error))completion;

- (void)shareableChatsInFolder:(NSInteger)folderId completion:(void (^_Nullable)(NSArray *_Nullable chats, TDError *_Nullable error))completion;

- (void)createInviteLinkForFolder:(NSInteger)folderId
							 name:(NSString *)name
						  chatIds:(NSArray *)chatIds
					   completion:(void (^_Nullable)(TDChatFolderInviteLink *_Nullable link, TDError *_Nullable error))completion;

- (void)editInviteLink:(NSString *)link
			 forFolder:(NSInteger)folderId
				  name:(NSString *)name
			   chatIds:(NSArray *)chatIds
			completion:(void (^_Nullable)(TDChatFolderInviteLink *_Nullable updated, TDError *_Nullable error))completion;

- (void)deleteInviteLink:(NSString *)link
			   forFolder:(NSInteger)folderId
			  completion:(void (^_Nullable)(TDError *_Nullable error))completion;

- (void)checkFolderInviteLink:(NSString *)link completion:(void (^_Nullable)(TDChatFolderInviteLinkInfo *_Nullable info, TDError *_Nullable error))completion;

- (void)joinFolderByInviteLink:(NSString *)link
					   chatIds:(nullable NSArray *)chatIds
					completion:(void (^_Nullable)(TDError *_Nullable error))completion;

- (void)chatFolderInviteLinkFromDeepLink:(NSString *)urlString
							  completion:(void (^_Nullable)(NSString *_Nullable inviteLink, TDError *_Nullable error))completion;

- (void)newChatsInFolder:(NSInteger)folderId completion:(void (^_Nullable)(NSArray *_Nullable chats, TDError *_Nullable error))completion;

- (void)addNewChats:(NSArray *_Nullable)chatIds
		   toFolder:(NSInteger)folderId
		 completion:(void (^_Nullable)(TDError *_Nullable error))completion;

#pragma mark - archive settings

- (void)archiveSettingsWithCompletion:(void (^_Nullable)(NSDictionary *_Nullable settings, TDError *_Nullable error))completion;

#pragma mark - search and recents

- (void)topChatsWithCompletion:(void (^_Nullable)(NSArray *_Nullable chats, TDError *_Nullable error))completion;

- (void)removeTopChat:(int64_t)chatId;

#pragma mark - chat titles

- (NSString *)cachedTitleForChatId:(int64_t)chatId;

- (void)setCachedTitle:(NSString *)title forChatId:(int64_t)chatId;

- (void)titleForChatId:(int64_t)chatId completion:(void (^_Nullable)(NSString *_Nullable title, TDError *_Nullable error))completion;

- (void)titlesForChatIds:(NSArray *)chatIds completion:(void (^_Nullable)(NSDictionary *_Nullable titles, TDError *_Nullable error))completion;

#pragma mark - account switch

- (void)resetChatListCachesForAccountSwitch;

@end

NS_ASSUME_NONNULL_END
