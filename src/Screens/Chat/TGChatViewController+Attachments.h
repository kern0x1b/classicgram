#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Attachments)
- (BOOL)cameraAvailable;
- (CGRect)attachAnchorRect;
- (UIImage *)pasteboardImage;
- (void)captureVideoRound:(BOOL)round;
- (Class)videoCaptureClass;

@end
