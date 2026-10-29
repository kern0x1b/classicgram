#import <Foundation/Foundation.h>
#import "TGChatListId.h"

@class TDChatFolder;
@class TDChatFolderName;
@class TDChatList;

NS_ASSUME_NONNULL_BEGIN

TDChatList *TGChatListToTD(TGChatListId list);
TGChatListId TGChatListIdFromTD(TDChatList *_Nullable list);
TGChatListId TGChatListIdFromObject(id _Nullable object);
TDChatFolderName *TGChatFolderNameForTitle(TDChatFolderName *_Nullable wireName, NSString *_Nullable title);
NSDictionary *_Nullable TGChatFolderRow(TDChatFolder *_Nullable folder, NSNumber *_Nullable folderId);
NSInteger TGUnreadChatCountFromUpdate(NSDictionary *_Nullable update, BOOL includesMuted);

NS_ASSUME_NONNULL_END
