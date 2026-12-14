#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (ReadState)
- (void)flushChannelViewMetricsExceptForIds:(NSSet *)exceptIds;
- (void)markVisibleMessagesRead;
- (NSInteger)unreadMessagesStillBelow;

@end
