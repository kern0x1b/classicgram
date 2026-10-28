#import <Foundation/Foundation.h>

@class TDChat;
@class TDChatEventAction;
@class TDMessage;
@class TDMessageSender;
@class TDChatAdministrator;
@class TDChatAdministratorRights;
@class TDChatInviteLink;
@class TDChatInviteLinkInfo;
@class TDChatInviteLinkMember;
@class TDChatJoinRequest;
@class TDChatMemberStatus;
@class TDChatPermissions;
@class TDSupergroup;
@class TDSupergroupFullInfo;
@class TDBasicGroupFullInfo;

NS_ASSUME_NONNULL_BEGIN

NSString *TGCMStatusName(TDChatMemberStatus * _Nullable status);
NSDictionary *TGCMFlatRights(TDChatAdministratorRights * _Nullable rights, BOOL isOwner,
	BOOL isAdministrator, BOOL isAnonymous, NSString * _Nullable customTitle);
NSDictionary *TGCMFlatPermissions(TDChatPermissions * _Nullable permissions);
NSDictionary *TGCMFlatComposerPermissions(TDChatPermissions * _Nullable memberPermissions,
	BOOL isAdminOrOwner, BOOL isMember, NSInteger slowModeDelay, double slowModeSecondsRemaining);
NSDictionary *TGCMManagementInfo(TDChat *chat, TDSupergroup * _Nullable supergroup,
	TDSupergroupFullInfo * _Nullable supergroupFull, TDBasicGroupFullInfo * _Nullable basicGroupFull);
NSDictionary * _Nullable TGCMFlatInviteLink(TDChatInviteLink * _Nullable link);
NSDictionary *TGCMFlatAdministrator(TDChatAdministrator *administrator, NSString *name);
NSDictionary *TGCMFlatJoinRequest(TDChatJoinRequest *request, NSString *name);
NSDictionary *TGCMFlatInviteLinkMember(TDChatInviteLinkMember *member, NSString *name);
NSDictionary *TGCMFlatInviteLinkPreview(TDChatInviteLinkInfo *info);
NSDictionary *TGCMFlatInactiveChat(TDChat *chat, TDSupergroup *supergroup);
int64_t TGCMSenderUserId(TDMessageSender *sender);
NSString *TGCMEventActionName(TDChatEventAction *action);
TDMessage * _Nullable TGCMEventMessage(TDChatEventAction *action);
BOOL TGCMEventCanReportNotSpam(TDChatEventAction *action);
int64_t TGCMEventTargetUserId(TDChatEventAction *action);
NSString *TGCMEventText(TDChatEventAction *action, NSString *who, NSString *target);

NS_ASSUME_NONNULL_END
