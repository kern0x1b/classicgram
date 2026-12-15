#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (MessageActions) <EKEventEditViewDelegate>
- (void)searchEverywhereForTag:(NSString *)tag;
- (void)showPhoneMenuFor:(NSString *)number atPoint:(CGPoint)where;
- (void)showPhoneMenuFor:(NSString *)number atPoint:(CGPoint)where
				firstName:(NSString *)firstName
				 lastName:(NSString *)lastName;

@end
