#import "TGFailedMessageTitle.h"

#import "TGFriendlyError.h"
#import "TGLocalization.h"
#import "TGStrings.h"

NSString *TGFailedMessageTitle(NSString *sendErrorMessage) {
	NSString *fallback = TGStr_Conversation_MessageDeliveryFailed();
	if (![sendErrorMessage isKindOfClass:[NSString class]] || !sendErrorMessage.length)
		return fallback;
	return TGFriendlyErrorText(sendErrorMessage, fallback);
}
