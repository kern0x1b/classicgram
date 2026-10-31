#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

NSString *TGScopeForChatFlags(BOOL isChannel, BOOL isGroup);
BOOL TGEffectiveChatMuted(BOOL useDefaultMuteFor, long long chatMuteFor, long long scopeDefaultMuteFor);

NS_ASSUME_NONNULL_END
