#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Navigation)
- (void)openProfileForUserId:(int64_t)userId;
- (void)openForwardOriginUser:(int64_t)userId title:(NSString *)title;
- (void)openForwardOriginChat:(int64_t)chatId
						title:(NSString *)title
					  message:(int64_t)messageId;
- (void)openCommentsForRow:(NSInteger)row;
- (void)openForwardOriginForRow:(NSInteger)row;

@end
