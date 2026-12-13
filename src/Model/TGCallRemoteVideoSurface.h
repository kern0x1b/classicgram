#import <UIKit/UIKit.h>

// A view that shows the remote party's video. The call session pushes decoded frames into it
// and clears it; the screen that owns the view creates it, so the session never builds UI.
@protocol TGCallRemoteVideoSurface <NSObject>

- (void)presentBGRABytes:(const uint8_t *)bytes width:(int)width height:(int)height bytesPerRow:(int)bytesPerRow;
- (void)clear;

@end
