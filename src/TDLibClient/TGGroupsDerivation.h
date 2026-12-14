#import <Foundation/Foundation.h>
#import "TDProfileTab.h"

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
NSString *TGGroupsStatusName(TDChatMemberStatus *_Nullable status);
NSDictionary *TGGroupsAdministratorRightFlags(TDChatMemberStatus *_Nullable status);
BOOL TGGroupsCanBeEdited(TDChatMemberStatus *_Nullable status);
TDProfileTabKind TGGroupsProfileTabKind(TDProfileTab *_Nullable tab);
NSString *TGTitleForAdministratorRightKey(NSString *_Nullable key);
NSString *TGTitleForMemberPermissionKey(NSString *_Nullable key);
NSString *TGMentionCandidateName(TDUser *user);
NSString *TGMentionCandidateUsername(TDUser *user);

TDChatPermissions *TGGroupsChatPermissions(NSDictionary *flags);
TDChatAdministratorRights *TGGroupsAdministratorRights(NSDictionary *flags);
BOOL TGGroupsChatPermissionsRestricted(TDChatPermissions *permissions);
NSDictionary *TGGroupsMemberIdentity(TDMessageSender *sender);
TDSupergroupMembersFilter *TGGroupsSupergroupMembersFilter(NSString *filter, NSString *query);
TDChatMembersFilter *TGGroupsChatMembersFilter(NSString *filter);
