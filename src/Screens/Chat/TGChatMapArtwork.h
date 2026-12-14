#import <UIKit/UIKit.h>

extern const CGFloat TGChatMapPinSide;

CGPoint TGChatMapPinTip(CGSize cardSize);
void TGChatMapDrawPin(CGContextRef ctx, CGPoint tip, CGFloat side);
UIImage *TGChatMapCardWithPin(UIImage *tile, CGSize points);
UIImage *TGChatMapCardForCoordinates(double latitude, double longitude, CGSize size);
