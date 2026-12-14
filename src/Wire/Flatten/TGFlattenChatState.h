#import <Foundation/Foundation.h>
#import "TDNotificationSettingsScope.h"

NS_ASSUME_NONNULL_BEGIN

TDNotificationSettingsScopeKind TGScopeForChatFlags(BOOL isChannel, BOOL isGroup);
BOOL TGEffectiveChatMuted(BOOL useDefaultMuteFor, long long chatMuteFor, long long scopeDefaultMuteFor);

NS_ASSUME_NONNULL_END
