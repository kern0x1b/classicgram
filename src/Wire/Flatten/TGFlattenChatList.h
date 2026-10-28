#import <Foundation/Foundation.h>
#import "TGChatListId.h"

@class TDChat;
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
NSDictionary *_Nullable TGChatListDetailRow(TDChat *_Nullable chat);
NSInteger TGUnreadContributionForChatRow(NSDictionary *_Nullable chat);
NSInteger TGUnreadBadgeCountInChatRows(NSArray *_Nullable chats, BOOL countsChats, BOOL includesMuted);
NSInteger TGUnreadChatCountFromUpdate(NSDictionary *_Nullable update, BOOL includesMuted);
BOOL TGChatFolderExclusionAllowsChat(NSDictionary *_Nullable folder, NSDictionary *_Nullable chat);

NS_ASSUME_NONNULL_END
