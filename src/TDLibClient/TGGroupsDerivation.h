#import <Foundation/Foundation.h>

@class TDChat;
@class TDBasicGroup;
@class TDBasicGroupFullInfo;
@class TDSupergroup;
@class TDSupergroupFullInfo;
@class TDChatPermissions;
@class TDChatAdministratorRights;

NSDictionary *TGGroupsBasicGroupInfo(int64_t chatId, TDChat *chat, TDBasicGroupFullInfo *full, TDBasicGroup *group);
NSDictionary *TGGroupsSupergroupInfo(int64_t chatId, TDChat *chat, TDSupergroup *group, TDSupergroupFullInfo *full);
TDChatPermissions *TGGroupsChatPermissions(NSDictionary *flags);
TDChatAdministratorRights *TGGroupsAdministratorRights(NSDictionary *flags);
BOOL TGGroupsChatPermissionsRestricted(TDChatPermissions *permissions);
