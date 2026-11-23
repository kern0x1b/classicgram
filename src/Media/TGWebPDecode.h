#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>

@class UIImage;

typedef UIImage *(^TGWebPImageRender)(CGSize size, void (^draw)(void));

@interface TGWebPDecodeToken : NSObject
- (BOOL)isValid;
- (void)invalidate;
@end

CGSize TGWebPScaledSize(CGSize source, CGFloat side);
UIImage *TGWebPDecodeAndScaleNow(NSString *path, CGFloat side, CGFloat scale, TGWebPImageRender render);
void TGWebPDecodeAndScale(NSString *path, CGFloat side, CGFloat scale, TGWebPImageRender render, TGWebPDecodeToken *token, void (^completion)(UIImage *image));
