#import "tg_button_group_metrics_tests.h"
#import "../../src/Views/TGButtonGroupMetrics.h"

TGTestOutcome TGButtonGroupMetricsTestNaturalSizeIsSixtyEightPerSegment(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, CGSizeEqualToSize(TGButtonGroupNaturalSize(2), CGSizeMake(138, 30)),
		"two segments are 138 by 30, the size the original switch gave them");
	TGTestExpectTrue(&outcome, CGSizeEqualToSize(TGButtonGroupNaturalSize(3), CGSizeMake(208, 30)),
		"each further segment adds a 68 point button and a 2 point divider");
	TGTestExpectTrue(&outcome, CGSizeEqualToSize(TGButtonGroupNaturalSize(0), CGSizeMake(0, 30)),
		"no segments take no width and keep the 30 point height");

	return outcome;
}

TGTestOutcome TGButtonGroupMetricsTestTwoSegmentsMatchTheCallsSwitch(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	CGSize size = TGButtonGroupNaturalSize(2);
	TGTestExpectTrue(&outcome, CGRectEqualToRect(TGButtonGroupSegmentFrame(0, 2, size), CGRectMake(0, 0, 68, 30)),
		"the first segment is the 68 point button at the left edge");
	TGTestExpectTrue(&outcome, CGRectEqualToRect(TGButtonGroupDividerFrame(0, 2, size), CGRectMake(68, 0, 2, 30)),
		"the divider sits between the two buttons, 2 points wide");
	TGTestExpectTrue(&outcome, CGRectEqualToRect(TGButtonGroupSegmentFrame(1, 2, size), CGRectMake(70, 0, 68, 30)),
		"the second segment starts after the divider and ends at the right edge");

	return outcome;
}

TGTestOutcome TGButtonGroupMetricsTestSegmentsTileTheWidth(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSUInteger counts[] = { 2, 3, 4, 5 };
	CGFloat widths[] = { 138, 151, 208, 300, 320, 375 };
	BOOL tiled = YES;
	for (NSUInteger c = 0; c < sizeof(counts) / sizeof(counts[0]); c++) {
		for (NSUInteger w = 0; w < sizeof(widths) / sizeof(widths[0]); w++) {
			NSUInteger count = counts[c];
			CGSize size = CGSizeMake(widths[w], 30);
			if (CGRectGetMinX(TGButtonGroupSegmentFrame(0, count, size)) != 0)
				tiled = NO;
			for (NSUInteger index = 0; index + 1 < count; index++) {
				CGRect segment = TGButtonGroupSegmentFrame(index, count, size);
				CGRect divider = TGButtonGroupDividerFrame(index, count, size);
				CGRect next = TGButtonGroupSegmentFrame(index + 1, count, size);
				if (CGRectGetMaxX(segment) != CGRectGetMinX(divider) || CGRectGetMaxX(divider) != CGRectGetMinX(next))
					tiled = NO;
			}
			if (CGRectGetMaxX(TGButtonGroupSegmentFrame(count - 1, count, size)) != widths[w])
				tiled = NO;
		}
	}
	TGTestExpectTrue(&outcome, tiled,
		"for every segment count and width, segments and dividers meet edge to edge and the last one reaches the right edge");

	return outcome;
}

TGTestOutcome TGButtonGroupMetricsTestSharedWidthRoundsDownLikeTheOriginal(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	CGSize size = CGSizeMake(300, 30);
	TGTestExpectTrue(&outcome, CGRectEqualToRect(TGButtonGroupSegmentFrame(0, 3, size), CGRectMake(0, 0, 98, 30)),
		"three segments in 300 points share 296 points, rounded down to 98 each");
	TGTestExpectTrue(&outcome, CGRectEqualToRect(TGButtonGroupDividerFrame(0, 3, size), CGRectMake(98, 0, 2, 30)),
		"the first divider follows the first 98 point segment");
	TGTestExpectTrue(&outcome, CGRectEqualToRect(TGButtonGroupSegmentFrame(1, 3, size), CGRectMake(100, 0, 98, 30)),
		"the middle segment starts after the first divider");
	TGTestExpectTrue(&outcome, CGRectEqualToRect(TGButtonGroupDividerFrame(1, 3, size), CGRectMake(198, 0, 2, 30)),
		"the second divider follows the middle segment");
	TGTestExpectTrue(&outcome, CGRectEqualToRect(TGButtonGroupSegmentFrame(2, 3, size), CGRectMake(200, 0, 100, 30)),
		"the last segment takes the rounding remainder so it reaches the right edge");

	return outcome;
}
