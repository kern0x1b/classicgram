#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (MediaTimestamps)
- (BOOL)openMediaTimestamp:(NSTimeInterval)seconds forRow:(NSInteger)row;
- (NSTimeInterval)mediaTimestampInMessage:(TGMessagePresentation *)m;

@end
