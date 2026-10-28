#import "TGChatListOutgoingState.h"
#import "TDMessage.h"
#import "TDMessageSendingState.h"

NSDictionary *TGChatListOutgoingState(TDMessage *message, BOOL hasReader) {
	TDMessageSendingState *sendingState = message.sendingState;
	BOOL isOutgoing = message.isOutgoing;
	BOOL failed = isOutgoing && sendingState.kind == TDMessageSendingStateKindMessageSendingStateFailed;
	BOOL pending = isOutgoing && !failed && sendingState != nil;

	return @{
		@"outgoing" : @(isOutgoing && hasReader && sendingState == nil),
		@"pending" : @(pending),
		@"failed" : @(failed),
	};
}
