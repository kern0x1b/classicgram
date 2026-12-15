#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Keyboard)
- (void)keyboardWillShow:(TGKeyboardWillShowPayload *)payload;
- (void)keyboardWillHide:(TGKeyboardWillHidePayload *)payload;
- (void)keyboardWillChangeFrame:(TGKeyboardWillChangeFramePayload *)payload;
- (void)layoutChatStackAnimated:(BOOL)animated duration:(NSTimeInterval)duration curve:(UIViewAnimationCurve)curve;
- (void)shiftForKeyboardHeight:(CGFloat)height;

@end
