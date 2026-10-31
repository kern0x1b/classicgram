#import <Foundation/Foundation.h>
#import "TGChatListId.h"

@class TDChatFolder;
@class TDChatFolderName;
@class TDChatList;

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, TGChatFolderFlagKey) {
	TGChatFolderFlagExcludeMuted,
	TGChatFolderFlagExcludeRead,
	TGChatFolderFlagExcludeArchived,
	TGChatFolderFlagIncludeContacts,
	TGChatFolderFlagIncludeNonContacts,
	TGChatFolderFlagIncludeBots,
	TGChatFolderFlagIncludeGroups,
	TGChatFolderFlagIncludeChannels,
};

typedef NS_ENUM(NSInteger, TGChatFolderChatIdsKey) {
	TGChatFolderChatIdsIncluded,
	TGChatFolderChatIdsExcluded,
};

TDChatList *TGChatListToTD(TGChatListId list);
BOOL TGChatListIdFromTD(TDChatList *_Nullable list, TGChatListId *listId);
TDChatFolder *TGChatFolderEmpty(void);
TDChatFolderName *TGChatFolderNameForTitle(TDChatFolderName *_Nullable wireName, NSString *_Nullable title);
BOOL TGChatFolderFlag(TDChatFolder *folder, TGChatFolderFlagKey key);
TDChatFolder *TGChatFolderWithFlag(TDChatFolder *folder, TGChatFolderFlagKey key, BOOL on);
NSArray<NSNumber *> *TGChatFolderChatIds(TDChatFolder *folder, TGChatFolderChatIdsKey key);
TDChatFolder *TGChatFolderWithChatIds(TDChatFolder *folder, TGChatFolderChatIdsKey key, NSArray<NSNumber *> *chatIds);

NS_ASSUME_NONNULL_END
