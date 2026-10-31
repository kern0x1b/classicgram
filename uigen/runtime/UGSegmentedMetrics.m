#import "UGSegmentedMetrics.h"

static const CGFloat kSegmentedGroupSegmentWidth = 68.0f;

static CGFloat UGSegmentedGap(UGSegmentedStyle style) {
	switch (style) {
		case UGSegmentedStyleButtonGroup:
			return 2.0f;
		case UGSegmentedStyleScopePlates:
			return 0.0f;
		case UGSegmentedStylePillTabs:
			return 6.0f;
	}
}

CGFloat UGSegmentedControlHeight(UGSegmentedStyle style) {
	switch (style) {
		case UGSegmentedStyleButtonGroup:
		case UGSegmentedStyleScopePlates:
			return 30.0f;
		case UGSegmentedStylePillTabs:
			return 27.0f;
	}
}

CGFloat UGSegmentedBarHeight(UGSegmentedStyle style) {
	switch (style) {
		case UGSegmentedStyleButtonGroup:
		case UGSegmentedStyleScopePlates:
			return 44.0f;
		case UGSegmentedStylePillTabs:
			return 36.0f;
	}
}

CGRect UGSegmentedControlFrame(UGSegmentedStyle style, CGFloat barWidth) {
	CGFloat top = floor((UGSegmentedBarHeight(style) - UGSegmentedControlHeight(style)) / 2);
	return CGRectMake(0, top, barWidth, UGSegmentedControlHeight(style));
}

static CGFloat UGSegmentedEachWidth(UGSegmentedStyle style, NSUInteger segmentCount, CGSize size, CGFloat inset) {
	CGFloat gaps = (CGFloat)(segmentCount - 1) * UGSegmentedGap(style);
	return floor((size.width - 2 * inset - gaps) / (CGFloat)segmentCount);
}

CGSize UGSegmentedGroupNaturalSize(NSUInteger segmentCount) {
	if (!segmentCount)
		return CGSizeMake(0, UGSegmentedControlHeight(UGSegmentedStyleButtonGroup));
	CGFloat gaps = (CGFloat)(segmentCount - 1) * UGSegmentedGap(UGSegmentedStyleButtonGroup);
	return CGSizeMake((CGFloat)segmentCount * kSegmentedGroupSegmentWidth + gaps,
		UGSegmentedControlHeight(UGSegmentedStyleButtonGroup));
}

CGRect UGSegmentedSegmentFrame(UGSegmentedStyle style, NSUInteger index, NSUInteger segmentCount, CGSize size, CGFloat inset) {
	CGFloat each = UGSegmentedEachWidth(style, segmentCount, size, inset);
	CGFloat x = inset + (CGFloat)index * (each + UGSegmentedGap(style));
	CGFloat width = (index + 1 == segmentCount) ? size.width - inset - x : each;
	return CGRectMake(x, 0, width, size.height);
}

CGRect UGSegmentedDividerFrame(UGSegmentedStyle style, NSUInteger index, NSUInteger segmentCount, CGSize size, CGFloat inset) {
	CGFloat each = UGSegmentedEachWidth(style, segmentCount, size, inset);
	CGFloat gap = UGSegmentedGap(style);
	CGFloat x = inset + (CGFloat)(index + 1) * each + (CGFloat)index * gap;
	return CGRectMake(x, 0, gap, size.height);
}
