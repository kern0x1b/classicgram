#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Report)
- (void)reportMessages:(NSArray *)messageIds optionId:(NSData *)optionId;
- (void)reportMessages:(NSArray *)messageIds optionId:(NSData *)optionId text:(NSString *)text;

@end
