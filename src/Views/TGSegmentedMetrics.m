#import "TGSegmentedMetrics.h"

static const CGFloat kSegmentedGroupSegmentWidth = 68.0f;

static CGFloat TGSegmentedGap(TGSegmentedStyle style) {
	switch (style) {
		case TGSegmentedStyleButtonGroup:
			return 2.0f;
		case TGSegmentedStyleScopePlates:
			return 0.0f;
		case TGSegmentedStylePillTabs:
			return 6.0f;
	}
}

CGFloat TGSegmentedControlHeight(TGSegmentedStyle style) {
	switch (style) {
		case TGSegmentedStyleButtonGroup:
		case TGSegmentedStyleScopePlates:
			return 30.0f;
		case TGSegmentedStylePillTabs:
			return 27.0f;
	}
}

static CGFloat TGSegmentedEachWidth(TGSegmentedStyle style, NSUInteger segmentCount, CGSize size, CGFloat inset) {
	CGFloat gaps = (CGFloat)(segmentCount - 1) * TGSegmentedGap(style);
	return floor((size.width - 2 * inset - gaps) / (CGFloat)segmentCount);
}

CGSize TGSegmentedGroupNaturalSize(NSUInteger segmentCount) {
	if (!segmentCount)
		return CGSizeMake(0, TGSegmentedControlHeight(TGSegmentedStyleButtonGroup));
	CGFloat gaps = (CGFloat)(segmentCount - 1) * TGSegmentedGap(TGSegmentedStyleButtonGroup);
	return CGSizeMake((CGFloat)segmentCount * kSegmentedGroupSegmentWidth + gaps,
		TGSegmentedControlHeight(TGSegmentedStyleButtonGroup));
}

CGRect TGSegmentedSegmentFrame(TGSegmentedStyle style, NSUInteger index, NSUInteger segmentCount, CGSize size, CGFloat inset) {
	CGFloat each = TGSegmentedEachWidth(style, segmentCount, size, inset);
	CGFloat x = inset + (CGFloat)index * (each + TGSegmentedGap(style));
	CGFloat width = (index + 1 == segmentCount) ? size.width - inset - x : each;
	return CGRectMake(x, 0, width, size.height);
}

CGRect TGSegmentedDividerFrame(TGSegmentedStyle style, NSUInteger index, NSUInteger segmentCount, CGSize size, CGFloat inset) {
	CGFloat each = TGSegmentedEachWidth(style, segmentCount, size, inset);
	CGFloat gap = TGSegmentedGap(style);
	CGFloat x = inset + (CGFloat)(index + 1) * each + (CGFloat)index * gap;
	return CGRectMake(x, 0, gap, size.height);
}
