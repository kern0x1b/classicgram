#import <Foundation/Foundation.h>
#import "TGGroupMembersFilter.h"

@class TDUser;
@class TDChatPermissions;
@class TDChatAdministratorRights;
@class TDChatInviteLink;
@class TDChatMemberStatus;
@class TDChatMembersFilter;
@class TDMessageSender;
@class TDSupergroupMembersFilter;
@class TDProfileTab;

NSArray *TGGroupsAdministratorRightKeys(void);
NSDictionary *TGGroupsAdministratorRightFlags(TDChatMemberStatus *_Nullable status);
BOOL TGGroupsCanBeEdited(TDChatMemberStatus *_Nullable status);
NSString *TGGroupsProfileTabName(TDProfileTab *_Nullable tab);
NSString *TGTitleForAdministratorRightKey(NSString *_Nullable key);
NSString *TGTitleForMemberPermissionKey(NSString *_Nullable key);
NSString *TGMentionCandidateName(TDUser *user);
NSString *TGMentionCandidateUsername(TDUser *user);

TDChatPermissions *TGGroupsChatPermissions(NSDictionary *flags);
TDChatAdministratorRights *TGGroupsAdministratorRights(NSDictionary *flags);
BOOL TGGroupsChatPermissionsRestricted(TDChatPermissions *permissions);
NSDictionary *TGGroupsMemberIdentity(TDMessageSender *sender);
TDSupergroupMembersFilter *TGGroupsSupergroupMembersFilter(TGGroupMembersFilter filter, NSString *query);
TDChatMembersFilter *TGGroupsChatMembersFilter(TGGroupMembersFilter filter);
