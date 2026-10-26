#import "TGSeenByStatusText.h"
#import "TGLocalization.h"
#import "TGStrings.h"

NSString *TGSeenByStatusText(NSString *unavailableReason) {
	if ([unavailableReason isEqualToString:@"tooOld"])
		return TGStr_Chat_SeenByTooOld();
	if ([unavailableReason isEqualToString:@"chatTooBig"])
		return TGStr_Chat_SeenByChatTooBig();
	if ([unavailableReason isKindOfClass:[NSString class]] && unavailableReason.length > 0)
		return TGStr_Chat_SeenByUnavailable();
	return TGStr_Conversation_ContextMenuNoViews();
}
