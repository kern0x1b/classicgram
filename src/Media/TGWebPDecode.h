#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>

@class UIImage;

typedef UIImage *(^TGWebPImageRender)(CGSize size, void (^draw)(void));

CGSize TGWebPScaledSize(CGSize source, CGFloat side);
UIImage *TGWebPDecodeAndScaleNow(NSString *path, CGFloat side, CGFloat scale, TGWebPImageRender render);
void TGWebPDecodeAndScale(NSString *path, CGFloat side, CGFloat scale, void (^completion)(UIImage *image));
