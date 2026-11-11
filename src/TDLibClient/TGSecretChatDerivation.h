#import <Foundation/Foundation.h>
#import "TDSecretChatState.h"

@class TDChatType;
@class TDError;

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, TGSecretChatStatus) {
	TGSecretChatStatusUnknown,
	TGSecretChatStatusNone,
	TGSecretChatStatusRejected,
	TGSecretChatStatusAwaitingEncryption,
	TGSecretChatStatusProcessing,
};

TDError *TGSecretChatFailure(void);
int32_t TGSecretChatSecretIdForType(TDChatType *_Nullable type);
int64_t TGSecretChatPeerUserIdForType(TDChatType *_Nullable type);
TGSecretChatStatus TGSecretChatStatusForState(TDSecretChatStateKind kind, BOOL isOutbound);
NSArray *_Nullable TGSecretKeyGridCells(NSData *_Nullable hash);

NS_ASSUME_NONNULL_END
