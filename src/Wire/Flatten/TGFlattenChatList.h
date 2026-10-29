#import <Foundation/Foundation.h>
#import "TGChatListId.h"

@class TDChatFolder;
@class TDChatFolderInviteLink;
@class TDChatFolderInviteLinkInfo;
@class TDChatFolderName;
@class TDChatList;

NS_ASSUME_NONNULL_BEGIN

TDChatList *TGChatListToTD(TGChatListId list);
TGChatListId TGChatListIdFromTD(TDChatList *_Nullable list);
TGChatListId TGChatListIdFromObject(id _Nullable object);
TDChatFolderName *TGChatFolderNameForTitle(TDChatFolderName *_Nullable wireName, NSString *_Nullable title);
NSDictionary *_Nullable TGChatFolderRow(TDChatFolder *_Nullable folder, NSNumber *_Nullable folderId);
NSDictionary *_Nullable TGChatFolderInviteLinkRow(TDChatFolderInviteLink *_Nullable link);
NSDictionary *_Nullable TGChatFolderInviteLinkInfoRow(TDChatFolderInviteLinkInfo *_Nullable info);
NSInteger TGUnreadChatCountFromUpdate(NSDictionary *_Nullable update, BOOL includesMuted);

NS_ASSUME_NONNULL_END
