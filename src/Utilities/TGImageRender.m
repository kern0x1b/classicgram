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

UIImage *TGImageDrawnAtPointSize(UIImage *source, CGSize points) {
	if (!source || points.width < 1 || points.height < 1)
		return source;
	CGFloat screen = [UIScreen mainScreen].scale;
	if (source.size.width * source.scale <= points.width * screen &&
		source.size.height * source.scale <= points.height * screen)
		return source;
	UIImage *smaller = TGRenderImage(points, NO, 0.0f, ^{
		[source drawInRect:CGRectMake(0, 0, points.width, points.height)];
	});
	return smaller ?: source;
}
