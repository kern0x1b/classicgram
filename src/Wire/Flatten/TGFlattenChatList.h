#import <Foundation/Foundation.h>
#import "TGChatListId.h"

@class TDChatFolder;
@class TDChatFolderName;
@class TDChatList;

NS_ASSUME_NONNULL_BEGIN

TDChatList *TGChatListToTD(TGChatListId list);
BOOL TGChatListIdFromTD(TDChatList *_Nullable list, TGChatListId *listId);
TDChatFolder *TGChatFolderEmpty(void);
TDChatFolderName *TGChatFolderNameForTitle(TDChatFolderName *_Nullable wireName, NSString *_Nullable title);
BOOL TGChatFolderFlag(TDChatFolder *folder, NSString *key);
TDChatFolder *TGChatFolderWithFlag(TDChatFolder *folder, NSString *key, BOOL on);
NSArray<NSNumber *> *TGChatFolderChatIds(TDChatFolder *folder, NSString *key);
TDChatFolder *TGChatFolderWithChatIds(TDChatFolder *folder, NSString *key, NSArray<NSNumber *> *chatIds);

NS_ASSUME_NONNULL_END
