#import "TGChatViewController.h"
#import "TGChatViewControllerInternal.h"
#import "TDLib.h"
#import "TGMessageService.h"
#import "TGIcons.h"
#import "TGTheme.h"
#import "TGMessageModel.h"

static NSNumber *TGCarriedSendState(TGMessagePresentation *message) {
	TDMessage *typed = message.message;
	if (!typed)
		return nil;
	switch (typed.sendingState.kind) {
		case TDMessageSendingStateKindMessageSendingStatePending:
			return @(TGChatSendStatePending);
		case TDMessageSendingStateKindMessageSendingStateFailed:
			return @(TGChatSendStateFailed);
		case TDMessageSendingStateKindUnknown:
			return @(TGChatSendStateSent);
	}
}

@implementation TGChatViewController (SendState)

- (TGChatSendState)sendStateForMessage:(TGMessagePresentation *)m {
	if (![m.messageId isKindOfClass:NSNumber.class] || !m.message.isOutgoing)
		return TGChatSendStateSent;
	NSNumber *messageId = m.messageId;
	NSNumber *known = self.sendStates[messageId];
	if (known)
		return (TGChatSendState)known.integerValue;

	NSNumber *carried = TGCarriedSendState(m);
	if (carried)
		return (TGChatSendState)carried.integerValue;

	if ([self.sendStatesRequested containsObject:messageId])
		return TGChatSendStateSent;

	[self.sendStatesRequested addObject:messageId];
	__weak typeof(self) weakSelf = self;
	[TGMessageService messageWithChatId:self.chatId
							  messageId:messageId.longLongValue
							 completion:^(TDMessage *message, TDError *error) {
								 TGChatViewController *strongSelf = weakSelf;
								 if (!strongSelf || error)
									 return;
								 TDMessageSendingState *sending = message.sendingState;
								 TGChatSendState state = TGChatSendStateSent;
								 if ([sending isKindOfClass:TDMessageSendingStateFailed.class])
									 state = TGChatSendStateFailed;
								 else if (sending)
									 state = TGChatSendStatePending;
								 NSNumber *before = strongSelf.sendStates[messageId];
								 strongSelf.sendStates[messageId] = @(state);
								 if (!before && state != TGChatSendStateSent) {
									 [strongSelf tg_invalidateLayoutForMessageId:messageId.longLongValue];
									 [strongSelf.table reloadData];
								 }
							 }];
	return TGChatSendStateSent;
}

- (BOOL)canResendMessage:(TGMessagePresentation *)m {
	if ([self sendStateForMessage:m] != TGChatSendStateFailed)
		return NO;
	return m.canRetry;
}

@end
