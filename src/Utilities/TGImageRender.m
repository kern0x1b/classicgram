#import "TGImageRender.h"

UIImage *TGRenderImage(CGSize size, BOOL opaque, CGFloat scale, void (^draw)(void)) {
	UIGraphicsBeginImageContextWithOptions(size, opaque, scale);
	if (!UIGraphicsGetCurrentContext()) {
		UIGraphicsEndImageContext();
		return nil;
	}
	draw();
	UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
	UIGraphicsEndImageContext();
	return image;
}
