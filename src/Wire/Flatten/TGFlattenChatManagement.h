#import <Foundation/Foundation.h>
#import "TDChatMemberStatus.h"

@class TDChat;
@class TDChatEventAction;
@class TDMessage;
@class TDMessageSender;
@class TDChatAdministrator;
@class TDChatAdministratorRights;
@class TDChatInviteLink;
@class TDChatInviteLinkInfo;
@class TDChatJoinRequest;
@class TDChatMemberStatus;
@class TDChatPermissions;
@class TDSupergroup;

NS_ASSUME_NONNULL_BEGIN

TDChatMemberStatusKind TGCMStatusKind(TDChatMemberStatus * _Nullable status);
NSDictionary *TGCMFlatInactiveChat(TDChat *chat, TDSupergroup *supergroup);
int64_t TGCMSenderUserId(TDMessageSender *sender);
NSString *TGCMEventActionName(TDChatEventAction *action);
TDMessage * _Nullable TGCMEventMessage(TDChatEventAction *action);
BOOL TGCMEventCanReportNotSpam(TDChatEventAction *action);
int64_t TGCMEventTargetUserId(TDChatEventAction *action);
NSString *TGCMMessageEditedText(TDChatEventAction *action, NSString *who);
NSString *TGCMMessageDeletedText(TDChatEventAction *action, NSString *who);
NSString *TGCMMemberPromotedText(TDChatEventAction *action, NSString *who, NSString *targetName);
NSString *TGCMMemberRestrictedText(TDChatEventAction *action, NSString *who, NSString *targetName);
NSString *TGCMMemberTagChangedText(TDChatEventAction *action, NSString *who, NSString *targetName);
NSString *TGCMMemberSubscriptionExtendedText(TDChatEventAction *action, NSString *who);
NSString *TGCMPermissionsChangedText(TDChatEventAction *action, NSString *who);
NSString *TGCMVolumeLevelChangedText(TDChatEventAction *action, NSString *who, NSString *targetName);
NSString *TGCMForumTopicCreatedText(TDChatEventAction *action, NSString *who);
NSString *TGCMForumTopicEditedText(TDChatEventAction *action, NSString *who);
NSString *TGCMForumTopicToggleIsClosedText(TDChatEventAction *action, NSString *who);
NSString *TGCMForumTopicToggleIsHiddenText(TDChatEventAction *action, NSString *who);
NSString *TGCMForumTopicDeletedText(TDChatEventAction *action, NSString *who);
NSString *TGCMForumTopicPinnedText(TDChatEventAction *action, NSString *who);
NSString *TGCMEventText(TDChatEventAction *action, NSString *who, NSString *target);

NS_ASSUME_NONNULL_END
