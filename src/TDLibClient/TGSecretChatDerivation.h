#import <Foundation/Foundation.h>
#import "TDSecretChatState.h"

@class TDChatType;
@class TDSecretChat;

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, TGSecretChatStatus) {
	TGSecretChatStatusUnknown,
	TGSecretChatStatusNone,
	TGSecretChatStatusRejected,
	TGSecretChatStatusAwaitingEncryption,
	TGSecretChatStatusProcessing,
};

NSString *_Nullable TGSecretChatStateName(TDSecretChatStateKind kind);
int32_t TGSecretChatSecretIdForType(TDChatType *_Nullable type);
int64_t TGSecretChatPeerUserIdForType(TDChatType *_Nullable type);
TGSecretChatStatus TGSecretChatStatusForStateName(NSString *_Nullable state, BOOL isOutbound);
NSDictionary *_Nullable TGSecretChatInfoFrom(TDSecretChat *secret, int64_t chatId, NSString *_Nullable name);
NSArray *_Nullable TGSecretKeyGridCells(NSData *_Nullable hash);

NS_ASSUME_NONNULL_END
