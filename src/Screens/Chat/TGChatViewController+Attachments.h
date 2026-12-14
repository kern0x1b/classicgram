#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Attachments)
- (BOOL)cameraAvailable;
- (UIImage *)pasteboardImage;
- (void)captureVideoRound:(BOOL)round;
- (Class)videoCaptureClass;

@end
