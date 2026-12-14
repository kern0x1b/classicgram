#import <UIKit/UIKit.h>
#import "TGCallRemoteVideoSurface.h"

@interface TGVideoFrameView : UIView <TGCallRemoteVideoSurface>

- (void)presentBGRABytes:(const uint8_t *)bytes width:(int)width height:(int)height bytesPerRow:(int)bytesPerRow;
- (void)clear;

@end
