#import "TGFlattenChatState.h"

NSString *TGScopeForChatFlags(BOOL isChannel, BOOL isGroup) {
	if (isChannel)
		return @"channels";
	if (isGroup)
		return @"groups";
	return @"private";
}

BOOL TGEffectiveChatMuted(BOOL useDefaultMuteFor, long long chatMuteFor, long long scopeDefaultMuteFor) {
	if (useDefaultMuteFor)
		return scopeDefaultMuteFor > 0;
	return chatMuteFor > 0;
}
