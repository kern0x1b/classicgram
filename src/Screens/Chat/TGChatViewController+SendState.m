#import "TGChatViewController.h"
#import "TGChatViewControllerInternal.h"
#import "TGClient.h"
#import "TGClient+Messages.h"
#import "TGIcons.h"
#import "TGTheme.h"
#import "TGMessageModel.h"

static NSString *TGCarriedSendState(id message) {
	TDMessage *typed = TGMessageModel(message);
	if (!typed)
		return nil;
	switch (typed.sendingState.kind) {
		case TDMessageSendingStateKindMessageSendingStatePending:
			return @"pending";
		case TDMessageSendingStateKindMessageSendingStateFailed:
			return @"failed";
		default:
			return @"sent";
	}
}

@implementation TGChatViewController (SendState)

- (NSString *)sendStateForMessage:(NSDictionary *)m {
	if (![m[@"id"] isKindOfClass:NSNumber.class] || !TGMessageModel(m).isOutgoing)
		return @"sent";
	NSNumber *messageId = m[@"id"];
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
	[[TGClient shared] sendingStateOfMessage:[messageId longLongValue]
									  inChat:self.chatId
								  completion:^(NSString *state, BOOL canRetry) {
									  TGChatViewController *strongSelf = weakSelf;
									  if (!strongSelf || !state.length)
										  return;
									  NSString *before = strongSelf.sendStates[messageId];
									  strongSelf.sendStates[messageId] = state;
									  if (!before && ![state isEqualToString:@"sent"]) {
										  [strongSelf tg_invalidateLayoutForMessageId:messageId.longLongValue];
										  [strongSelf.table reloadData];
									  }
								  }];
	return @"sent";
}

- (BOOL)canResendMessage:(NSDictionary *)m {
	if (![[self sendStateForMessage:m] isEqualToString:@"failed"])
		return NO;
	return [m[@"canRetry"] boolValue];
}

@end
