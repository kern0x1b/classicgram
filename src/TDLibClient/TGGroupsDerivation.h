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
@class TDProfileTab;

NSArray *TGGroupsAdministratorRightKeys(void);
NSString *TGGroupsStatusName(TDChatMemberStatus *_Nullable status);
NSString *TGGroupsProfileTabName(TDProfileTab *_Nullable tab);
NSString *TGTitleForAdministratorRightKey(NSString *_Nullable key);
NSString *TGTitleForMemberPermissionKey(NSString *_Nullable key);
NSDictionary *TGMentionCandidate(int64_t userId, NSString *_Nullable username,
	NSString *_Nullable firstName, NSString *_Nullable lastName,
	NSString *_Nullable fallbackName);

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
