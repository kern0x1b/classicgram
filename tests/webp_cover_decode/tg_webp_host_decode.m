#import "UIImage+WebP.h"
#import "UIKit.h"
#import <webp/decode.h>

@implementation UIImage (WebP)

+ (UIImage *)convertFromWebP:(NSString *)filePath
			  compressedData:(__autoreleasing NSData **)compressedData
					   error:(NSError **)error {
	NSData *data = [NSData dataWithContentsOfFile:filePath
										  options:NSDataReadingMappedIfSafe
											error:NULL];
	if (!data.length)
		return nil;
	if (compressedData)
		*compressedData = data;

	int width = 0, height = 0;
	if (!WebPGetInfo(data.bytes, data.length, &width, &height) ||
		width <= 0 || height <= 0)
		return nil;

	size_t stride = (size_t)width * 4;
	size_t size = stride * (size_t)height;
	uint8_t *pixels = malloc(size);
	if (!pixels)
		return nil;
	if (!WebPDecodeRGBAInto(data.bytes, data.length, pixels, size, (int)stride)) {
		free(pixels);
		return nil;
	}

	NSData *rgba = [NSData dataWithBytesNoCopy:pixels length:size freeWhenDone:YES];
	return [UIImage tgHostImageWithRGBAData:rgba width:(NSUInteger)width height:(NSUInteger)height];
}

@end
