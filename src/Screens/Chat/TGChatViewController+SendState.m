#import "TGChatViewController.h"
#import "TGChatViewControllerInternal.h"
#import "TDLib.h"
#import "TGMessageService.h"
#import "TGIcons.h"
#import "TGTheme.h"
#import "TGMessageModel.h"

static NSString *TGCarriedSendState(TGMessagePresentation *message) {
	TDMessage *typed = message.message;
	if (!typed)
		return nil;
	switch (typed.sendingState.kind) {
		case TDMessageSendingStateKindMessageSendingStatePending:
			return @"pending";
		case TDMessageSendingStateKindMessageSendingStateFailed:
			return @"failed";
		case TDMessageSendingStateKindUnknown:
			return @"sent";
	}
}

@implementation TGChatViewController (SendState)

- (NSString *)sendStateForMessage:(TGMessagePresentation *)m {
	if (![m.messageId isKindOfClass:NSNumber.class] || !m.message.isOutgoing)
		return @"sent";
	NSNumber *messageId = m.messageId;
	NSString *known = self.sendStates[messageId];
	if (known)
		return known;

	NSString *carried = TGCarriedSendState(m);
	if (carried.length)
		return carried;

	if ([self.sendStatesRequested containsObject:messageId])
		return @"sent";

	[self.sendStatesRequested addObject:messageId];
	__weak typeof(self) weakSelf = self;
	[TGMessageService messageWithChatId:self.chatId
							  messageId:messageId.longLongValue
							 completion:^(TDMessage *message, TDError *error) {
								 TGChatViewController *strongSelf = weakSelf;
								 if (!strongSelf || error)
									 return;
								 TDMessageSendingState *sending = message.sendingState;
								 NSString *state = @"sent";
								 if ([sending isKindOfClass:TDMessageSendingStateFailed.class])
									 state = @"failed";
								 else if (sending)
									 state = @"pending";
								 NSString *before = strongSelf.sendStates[messageId];
								 strongSelf.sendStates[messageId] = state;
								 if (!before && ![state isEqualToString:@"sent"]) {
									 [strongSelf tg_invalidateLayoutForMessageId:messageId.longLongValue];
									 [strongSelf.table reloadData];
								 }
							 }];
	return @"sent";
}

- (BOOL)canResendMessage:(TGMessagePresentation *)m {
	if (![[self sendStateForMessage:m] isEqualToString:@"failed"])
		return NO;
	return m.canRetry;
}

@end
