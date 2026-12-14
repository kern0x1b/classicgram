#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (LinkHitTesting)
- (void)runHeldLinkOption:(NSString *)chosen;
- (void)runBankCardOptionIndex:(NSInteger)index;
- (void)followBankCardNumber:(NSString *)cardNumber;
- (void)showHeldLinkSheetFor:(NSString *)url;
- (NSString *)urlInLabel:(UILabel *)label atPoint:(CGPoint)point;

@end
