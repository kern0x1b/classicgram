#import <Foundation/Foundation.h>
#import "TGGroupMemberRow.h"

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
BOOL TGGroupsCanBeEdited(TDChatMemberStatus *_Nullable status);
NSString *TGGroupsProfileTabName(TDProfileTab *_Nullable tab);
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
TDSupergroupMembersFilter *TGGroupsSupergroupMembersFilter(NSString *filter, NSString *query);
TDChatMembersFilter *TGGroupsChatMembersFilter(NSString *filter);
