#import "TGChatViewControllerInternal.h"

typedef NS_ENUM(NSInteger, TGChatSendState) {
	TGChatSendStateSent,
	TGChatSendStatePending,
	TGChatSendStateFailed,
};

@interface TGChatViewController (SendState)
- (TGChatSendState)sendStateForMessage:(TGMessagePresentation *)m;
- (BOOL)canResendMessage:(TGMessagePresentation *)m;

@end
