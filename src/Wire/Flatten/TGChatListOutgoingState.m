#import "TGChatListOutgoingState.h"
#import "TDMessageSendingState.h"
#import "TGFlattenValues.h"

NSDictionary *TGChatListOutgoingState(NSDictionary *lastMessage, BOOL hasReader) {
	NSDictionary *message = [lastMessage isKindOfClass:[NSDictionary class]] ? lastMessage : nil;
	NSDictionary *sendingState = [TGFlattenDictOf(message)[@"sending_state"] isKindOfClass:[NSDictionary class]]
		? TGFlattenDictOf(message)[@"sending_state"]
		: nil;
	NSString *sendingStateType = [TGFlattenDictOf(sendingState)[@"@type"] isKindOfClass:[NSString class]]
		? TGFlattenDictOf(sendingState)[@"@type"]
		: @"";
	BOOL isOutgoing = TGFlattenBool(TGFlattenDictOf(message)[@"is_outgoing"]);
	BOOL failed = isOutgoing && TDMessageSendingStateKindForTypeName(sendingStateType) == TDMessageSendingStateKindMessageSendingStateFailed;
	BOOL pending = isOutgoing && !failed && sendingState != nil;

	return @{
		@"outgoing" : @(isOutgoing && hasReader && sendingState == nil),
		@"pending" : @(pending),
		@"failed" : @(failed),
	};
}
