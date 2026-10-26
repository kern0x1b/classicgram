#import "TGLocalization.h"

static UIImage *TGHorizontallyFlipped(UIImage *image) {
	UIGraphicsBeginImageContextWithOptions(image.size, NO, image.scale);
	CGContextRef ctx = UIGraphicsGetCurrentContext();
	CGContextTranslateCTM(ctx, image.size.width, 0);
	CGContextScaleCTM(ctx, -1, 1);
	[image drawAtPoint:CGPointZero];
	UIImage *flipped = UIGraphicsGetImageFromCurrentImageContext();
	UIGraphicsEndImageContext();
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

void TGApplyRTLTableMirroring(UITableView *tableView) {
	tableView.transform = TGLocalizedIsRTL()
		? CGAffineTransformMakeScale(-1, 1)
		: CGAffineTransformIdentity;
}

void TGApplyRTLCellMirroring(UITableViewCell *cell) {
	CGAffineTransform t = TGLocalizedIsRTL()
		? CGAffineTransformMakeScale(-1, 1)
		: CGAffineTransformIdentity;
	cell.imageView.transform = t;
	cell.textLabel.transform = t;
	cell.detailTextLabel.transform = t;
	if (TGLocalizedIsRTL()) {
		cell.textLabel.textAlignment = NSTextAlignmentRight;
		cell.detailTextLabel.textAlignment = NSTextAlignmentRight;
	}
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
