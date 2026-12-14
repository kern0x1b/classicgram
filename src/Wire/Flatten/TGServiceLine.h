#import <Foundation/Foundation.h>
#import "TDLib.h"

NS_ASSUME_NONNULL_BEGIN

@class TDMessage;
@class TDMessageCall;
@class TDMessageGroupCall;
@class TDMessageSender;
@class TGFlattenContext;

int64_t TGServiceTypedSenderId(TDMessageSender *sender);
NSString *TGServiceUserName(TGFlattenContext *context, int64_t userId);
NSString *TGServiceTitleForChat(TGFlattenContext *context, int64_t chatId);
NSString *TGServiceLine(TGFlattenContext *context, TDMessage *message,
	NSString *actor, BOOL named, BOOL mine, BOOL isChannel, BOOL isSecretChat);
NSString *TGServiceTimeWords(NSInteger seconds);
NSString *TGServiceCallLine(TDMessageCall *call, BOOL mine);
NSString *TGServiceGroupCallLine(TDMessageGroupCall *call, BOOL mine);
BOOL TGDrawableMessageKind(TDMessageContentKind contentKind);
NSString *TGUnsupportedMessageTextValue(void);

NSString *_Nullable TGPinnedDescriptorForContentKind(TDMessageContentKind contentKind);
NSString *_Nullable TGComposePinnedNotice(NSString *actor, NSString *_Nullable descriptor);

NS_ASSUME_NONNULL_END
