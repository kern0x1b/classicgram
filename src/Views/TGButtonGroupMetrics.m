#import "TGButtonGroupMetrics.h"

static const CGFloat kButtonGroupSegmentWidth = 68.0f;
static const CGFloat kButtonGroupDividerWidth = 2.0f;
static const CGFloat kButtonGroupHeight = 30.0f;

static CGFloat TGButtonGroupEvenSegmentWidth(NSUInteger segmentCount, CGFloat width) {
	CGFloat dividers = (CGFloat)(segmentCount - 1) * kButtonGroupDividerWidth;
	return floor((width - dividers) / (CGFloat)segmentCount);
}

CGSize TGButtonGroupNaturalSize(NSUInteger segmentCount) {
	if (!segmentCount)
		return CGSizeMake(0, kButtonGroupHeight);
	CGFloat dividers = (CGFloat)(segmentCount - 1) * kButtonGroupDividerWidth;
	return CGSizeMake((CGFloat)segmentCount * kButtonGroupSegmentWidth + dividers, kButtonGroupHeight);
}

CGRect TGButtonGroupSegmentFrame(NSUInteger index, NSUInteger segmentCount, CGSize size) {
	CGFloat even = TGButtonGroupEvenSegmentWidth(segmentCount, size.width);
	CGFloat x = (CGFloat)index * (even + kButtonGroupDividerWidth);
	CGFloat width = (index + 1 == segmentCount) ? size.width - x : even;
	return CGRectMake(x, 0, width, size.height);
}

CGRect TGButtonGroupDividerFrame(NSUInteger index, NSUInteger segmentCount, CGSize size) {
	CGFloat even = TGButtonGroupEvenSegmentWidth(segmentCount, size.width);
	CGFloat x = (CGFloat)(index + 1) * even + (CGFloat)index * kButtonGroupDividerWidth;
	return CGRectMake(x, 0, kButtonGroupDividerWidth, size.height);
}
