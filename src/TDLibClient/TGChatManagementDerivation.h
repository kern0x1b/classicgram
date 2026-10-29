#import <Foundation/Foundation.h>

@class TDChatAdministratorRights;
@class TDChatMemberStatus;

NS_ASSUME_NONNULL_BEGIN

BOOL TGChatMemberIsOwner(TDChatMemberStatus *_Nullable status);
BOOL TGChatMemberIsAdministrator(TDChatMemberStatus *_Nullable status);
BOOL TGChatMemberIsMember(TDChatMemberStatus *_Nullable status);
TDChatAdministratorRights *_Nullable TGChatMemberRights(TDChatMemberStatus *_Nullable status);

NS_ASSUME_NONNULL_END
