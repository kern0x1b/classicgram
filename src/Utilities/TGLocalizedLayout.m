#import "TGLocalizedLayout.h"
#import "TGLocalization.h"
#import "TGImageRender.h"
#import "TGMirroredRect.h"

NSTextAlignment TGLocalizedLeadingTextAlignment(void) {
	return [[TGLocalization shared] installedPackIsRTL] ? NSTextAlignmentRight : NSTextAlignmentLeft;
}

CGRect TGLocalizedMirroredRect(CGRect rect, CGFloat containerWidth) {
	return TGMirroredRectInContainer(rect, containerWidth, TGLocalizedIsRTL());
}

static UIImage *TGHorizontallyFlipped(UIImage *image) {
	UIImage *flipped = TGRenderImage(image.size, NO, image.scale, ^{
		CGContextRef ctx = UIGraphicsGetCurrentContext();
		CGContextTranslateCTM(ctx, image.size.width, 0);
		CGContextScaleCTM(ctx, -1, 1);
		[image drawAtPoint:CGPointZero];
	});
	return flipped;
}

UIImage *TGLocalizedDirectionalStretchableImage(UIImage *image, NSInteger leftCapWidth) {
	if (!image)
		return nil;
	if (![[TGLocalization shared] installedPackIsRTL])
		return [image stretchableImageWithLeftCapWidth:(int)leftCapWidth topCapHeight:0];

	NSInteger mirroredLeftCap = (NSInteger)image.size.width - leftCapWidth - 1;
	if (mirroredLeftCap < 0)
		mirroredLeftCap = 0;
	UIImage *flipped = TGHorizontallyFlipped(image);
	return [flipped stretchableImageWithLeftCapWidth:(int)mirroredLeftCap topCapHeight:0];
}

UIImage *TGLocalizedDirectionalImage(UIImage *image) {
	if (!image)
		return nil;
	if (![[TGLocalization shared] installedPackIsRTL])
		return image;
	return TGHorizontallyFlipped(image);
}

void TGApplyRTLHeaderMirroring(UIView *headerOrFooterView) {
	if (!headerOrFooterView)
		return;
	CGAffineTransform t = TGLocalizedIsRTL()
		? CGAffineTransformMakeScale(-1, 1)
		: CGAffineTransformIdentity;
	for (UIView *sub in headerOrFooterView.subviews) {
		if ([sub isKindOfClass:[UILabel class]])
			sub.transform = t;
		else
			TGApplyRTLHeaderMirroring(sub);
	}
}
