#import "TGWebPDecode.h"
#import "UIImage+WebP.h"
#import "TGImageRender.h"

@implementation TGWebPDecodeToken {
	BOOL _valid;
}

- (instancetype)init {
	self = [super init];
	if (self)
		_valid = YES;
	return self;
}

- (BOOL)isValid {
	@synchronized (self) {
		return _valid;
	}
}

- (void)invalidate {
	@synchronized (self) {
		_valid = NO;
	}
}

@end

CGSize TGWebPScaledSize(CGSize source, CGFloat side) {
	if (source.width <= 0 || source.height <= 0)
		return CGSizeZero;
	CGFloat factor = MIN(side / source.width, side / source.height);
	CGSize target = CGSizeMake(floor(source.width * factor), floor(source.height * factor));
	if (target.width < 1 || target.height < 1)
		return CGSizeZero;
	return target;
}

UIImage *TGWebPDecodeAndScaleNow(NSString *path, CGFloat side, CGFloat scale, TGWebPImageRender render) {
	if (!path.length || !render)
		return nil;
	UIImage *result = nil;
	@autoreleasepool {
		UIImage *decoded = [UIImage convertFromWebP:path compressedData:nil error:nil];
		if (!decoded)
			return nil;
		CGSize source = decoded.size;
		CGSize target = TGWebPScaledSize(source, side);
		if (CGSizeEqualToSize(target, CGSizeZero))
			return nil;
		result = render(target, ^{
			[decoded drawInRect:CGRectMake(0, 0, target.width, target.height)];
		});
	}
	return result;
}

void TGWebPDecodeAndScale(NSString *path, CGFloat side, CGFloat scale, TGWebPImageRender render, TGWebPDecodeToken *token, void (^completion)(UIImage *image)) {
	if (!completion)
		return;
	NSString *pathCopy = [path copy];
	TGWebPImageRender imageRender = [render copy];
	TGWebPDecodeToken *decodeToken = token;
	void (^delivery)(UIImage *) = [completion copy];
	static dispatch_queue_t decodeQueue;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		decodeQueue = dispatch_queue_create("tg.webp.decode", DISPATCH_QUEUE_SERIAL);
	});
	dispatch_async(decodeQueue, ^{
		if (decodeToken && ![decodeToken isValid])
			return;
		TGWebPImageRender effectiveRender = imageRender ?: ^UIImage *(CGSize size, void (^draw)(void)) {
			return TGRenderImage(size, NO, scale, draw);
		};
		UIImage *image = TGWebPDecodeAndScaleNow(pathCopy, side, scale, effectiveRender);
		dispatch_async(dispatch_get_main_queue(), ^{
			if (decodeToken && ![decodeToken isValid])
				return;
			delivery(image);
		});
	});
}
