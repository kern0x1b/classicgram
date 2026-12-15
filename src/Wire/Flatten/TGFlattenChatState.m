#import "TGFlattenChatState.h"

TDNotificationSettingsScopeKind TGScopeForChatFlags(BOOL isChannel, BOOL isGroup) {
	if (isChannel)
		return TDNotificationSettingsScopeKindNotificationSettingsScopeChannelChats;
	if (isGroup)
		return TDNotificationSettingsScopeKindNotificationSettingsScopeGroupChats;
	return TDNotificationSettingsScopeKindNotificationSettingsScopePrivateChats;
}

BOOL TGEffectiveChatMuted(BOOL useDefaultMuteFor, long long chatMuteFor, long long scopeDefaultMuteFor) {
	if (useDefaultMuteFor)
		return scopeDefaultMuteFor > 0;
	return chatMuteFor > 0;
}
