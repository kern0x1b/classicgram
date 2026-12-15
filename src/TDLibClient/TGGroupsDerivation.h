#import <Foundation/Foundation.h>
#import "TGGroupMemberRow.h"
#import "TDProfileTab.h"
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
BOOL TGGroupsCanBeEdited(TDChatMemberStatus *_Nullable status);
TDProfileTabKind TGGroupsProfileTabKind(TDProfileTab *_Nullable tab);
NSString *TGTitleForAdministratorRightKey(NSString *_Nullable key);
NSString *TGTitleForMemberPermissionKey(NSString *_Nullable key);
NSString *TGMentionCandidateName(TDUser *user);
NSString *TGMentionCandidateUsername(TDUser *user);

TDChatAdministratorRights *TGGroupsAdministratorRightsOf(TDChatMemberStatus *_Nullable status);
BOOL TGGroupsChatPermissionsRestricted(TDChatPermissions *permissions);
typedef struct {
	BOOL isChat;
	int64_t userId;
	int64_t chatId;
} TGGroupMemberIdentity;

TGGroupMemberIdentity TGGroupsMemberIdentity(TDMessageSender *sender);
TGGroupMemberStatus TGGroupsMemberStatusOf(TDChatMemberStatus *_Nullable status);
TDSupergroupMembersFilter *TGGroupsSupergroupMembersFilter(TGGroupMembersFilter filter, NSString *query);
TDChatMembersFilter *TGGroupsChatMembersFilter(TGGroupMembersFilter filter);
