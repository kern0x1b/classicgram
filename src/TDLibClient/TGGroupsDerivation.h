#import <Foundation/Foundation.h>

@class TDChat;
@class TDBasicGroup;
@class TDBasicGroupFullInfo;
@class TDSupergroup;
@class TDSupergroupFullInfo;
@class TDChatPermissions;
@class TDChatAdministratorRights;
@class TDChatInviteLink;
@class TDChatMemberStatus;
@class TDChatMembersFilter;
@class TDMessageSender;
@class TDSupergroupMembersFilter;

NSDictionary *TGGroupsBasicGroupInfo(int64_t chatId, TDChat *chat, TDBasicGroupFullInfo *full, TDBasicGroup *group);
NSDictionary *TGGroupsSupergroupInfo(int64_t chatId, TDChat *chat, TDSupergroup *group, TDSupergroupFullInfo *full);
TDChatPermissions *TGGroupsChatPermissions(NSDictionary *flags);
TDChatAdministratorRights *TGGroupsAdministratorRights(NSDictionary *flags);
BOOL TGGroupsChatPermissionsRestricted(TDChatPermissions *permissions);
NSDictionary *TGGroupsMemberIdentity(TDMessageSender *sender);
NSDictionary *TGGroupsMemberRestriction(TDChatMemberStatus *status);
NSDictionary *TGGroupsInviteLinkInfo(TDChatInviteLink *link);
TDSupergroupMembersFilter *TGGroupsSupergroupMembersFilter(NSString *filter, NSString *query);
TDChatMembersFilter *TGGroupsChatMembersFilter(NSString *filter);
