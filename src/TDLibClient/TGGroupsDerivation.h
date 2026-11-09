#import <Foundation/Foundation.h>

@class TDChat;
@class TDUser;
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
@class TDProfileTab;

NSArray *TGGroupsAdministratorRightKeys(void);
NSString *TGGroupsStatusName(TDChatMemberStatus *_Nullable status);
NSDictionary *TGGroupsAdministratorRightFlags(TDChatMemberStatus *_Nullable status);
BOOL TGGroupsCanBeEdited(TDChatMemberStatus *_Nullable status);
NSString *TGGroupsProfileTabName(TDProfileTab *_Nullable tab);
NSString *TGTitleForAdministratorRightKey(NSString *_Nullable key);
NSString *TGTitleForMemberPermissionKey(NSString *_Nullable key);
NSString *TGMentionCandidateName(TDUser *user);
NSString *TGMentionCandidateUsername(TDUser *user);

NSDictionary *TGGroupsBasicGroupInfo(int64_t chatId, TDChat *chat, TDBasicGroupFullInfo *full, TDBasicGroup *group);
NSDictionary *TGGroupsSupergroupInfo(int64_t chatId, TDChat *chat, TDSupergroup *group, TDSupergroupFullInfo *full);
TDChatPermissions *TGGroupsChatPermissions(NSDictionary *flags);
TDChatAdministratorRights *TGGroupsAdministratorRights(NSDictionary *flags);
BOOL TGGroupsChatPermissionsRestricted(TDChatPermissions *permissions);
NSDictionary *TGGroupsMemberIdentity(TDMessageSender *sender);
TDSupergroupMembersFilter *TGGroupsSupergroupMembersFilter(NSString *filter, NSString *query);
TDChatMembersFilter *TGGroupsChatMembersFilter(NSString *filter);
