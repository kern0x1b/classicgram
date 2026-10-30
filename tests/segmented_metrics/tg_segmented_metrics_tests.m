#import "tg_segmented_metrics_tests.h"
#import "../../src/Views/TGSegmentedMetrics.h"

TGTestOutcome TGSegmentedMetricsTestNaturalSizeIsSixtyEightPerSegment(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, CGSizeEqualToSize(TGSegmentedGroupNaturalSize(2), CGSizeMake(138, 30)),
		"two segments are 138 by 30, the size the original switch gave them");
	TGTestExpectTrue(&outcome, CGSizeEqualToSize(TGSegmentedGroupNaturalSize(3), CGSizeMake(208, 30)),
		"each further segment adds a 68 point button and a 2 point divider");
	TGTestExpectTrue(&outcome, CGSizeEqualToSize(TGSegmentedGroupNaturalSize(0), CGSizeMake(0, 30)),
		"no segments take no width and keep the 30 point height");

	return outcome;
}

TGTestOutcome TGSegmentedMetricsTestTwoSegmentsMatchTheCallsSwitch(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	CGSize size = TGSegmentedGroupNaturalSize(2);
	TGTestExpectTrue(&outcome,
		CGRectEqualToRect(TGSegmentedSegmentFrame(TGSegmentedStyleButtonGroup, 0, 2, size, 0), CGRectMake(0, 0, 68, 30)),
		"the first segment is the 68 point button at the left edge");
	TGTestExpectTrue(&outcome,
		CGRectEqualToRect(TGSegmentedDividerFrame(TGSegmentedStyleButtonGroup, 0, 2, size, 0), CGRectMake(68, 0, 2, 30)),
		"the divider sits between the two buttons, 2 points wide");
	TGTestExpectTrue(&outcome,
		CGRectEqualToRect(TGSegmentedSegmentFrame(TGSegmentedStyleButtonGroup, 1, 2, size, 0), CGRectMake(70, 0, 68, 30)),
		"the second segment starts after the divider and ends at the right edge");

	return outcome;
}

TGTestOutcome TGSegmentedMetricsTestSegmentsTileTheWidth(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGSegmentedStyle styles[] = { TGSegmentedStyleButtonGroup, TGSegmentedStyleScopePlates, TGSegmentedStylePillTabs };
	CGFloat gaps[] = { 2, 0, 6 };
	CGFloat insets[] = { 0, 6, 6 };
	NSUInteger counts[] = { 2, 3, 4, 5 };
	CGFloat widths[] = { 138, 151, 208, 300, 320, 375 };
	BOOL tiled = YES;
	for (NSUInteger s = 0; s < sizeof(styles) / sizeof(styles[0]); s++) {
		for (NSUInteger c = 0; c < sizeof(counts) / sizeof(counts[0]); c++) {
			for (NSUInteger w = 0; w < sizeof(widths) / sizeof(widths[0]); w++) {
				NSUInteger count = counts[c];
				CGSize size = CGSizeMake(widths[w], 30);
				if (CGRectGetMinX(TGSegmentedSegmentFrame(styles[s], 0, count, size, insets[s])) != insets[s])
					tiled = NO;
				for (NSUInteger index = 0; index + 1 < count; index++) {
					CGRect segment = TGSegmentedSegmentFrame(styles[s], index, count, size, insets[s]);
					CGRect next = TGSegmentedSegmentFrame(styles[s], index + 1, count, size, insets[s]);
					if (CGRectGetMaxX(segment) + gaps[s] != CGRectGetMinX(next))
						tiled = NO;
					if (styles[s] == TGSegmentedStyleButtonGroup) {
						CGRect divider = TGSegmentedDividerFrame(styles[s], index, count, size, insets[s]);
						if (CGRectGetMaxX(segment) != CGRectGetMinX(divider) || CGRectGetMaxX(divider) != CGRectGetMinX(next))
							tiled = NO;
					}
				}
				if (CGRectGetMaxX(TGSegmentedSegmentFrame(styles[s], count - 1, count, size, insets[s])) != widths[w] - insets[s])
					tiled = NO;
			}
		}
	}
	TGTestExpectTrue(&outcome, tiled,
		"for every style, count and width, segments meet with the style's gap, the first starts at the inset and the last ends at the far inset");

	return outcome;
}

TGTestOutcome TGSegmentedMetricsTestSharedWidthRoundsDownLikeTheOriginal(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	CGSize size = CGSizeMake(300, 30);
	TGTestExpectTrue(&outcome,
		CGRectEqualToRect(TGSegmentedSegmentFrame(TGSegmentedStyleButtonGroup, 0, 3, size, 0), CGRectMake(0, 0, 98, 30)),
		"three segments in 300 points share 296 points, rounded down to 98 each");
	TGTestExpectTrue(&outcome,
		CGRectEqualToRect(TGSegmentedDividerFrame(TGSegmentedStyleButtonGroup, 0, 3, size, 0), CGRectMake(98, 0, 2, 30)),
		"the first divider follows the first 98 point segment");
	TGTestExpectTrue(&outcome,
		CGRectEqualToRect(TGSegmentedSegmentFrame(TGSegmentedStyleButtonGroup, 1, 3, size, 0), CGRectMake(100, 0, 98, 30)),
		"the middle segment starts after the first divider");
	TGTestExpectTrue(&outcome,
		CGRectEqualToRect(TGSegmentedDividerFrame(TGSegmentedStyleButtonGroup, 1, 3, size, 0), CGRectMake(198, 0, 2, 30)),
		"the second divider follows the middle segment");
	TGTestExpectTrue(&outcome,
		CGRectEqualToRect(TGSegmentedSegmentFrame(TGSegmentedStyleButtonGroup, 2, 3, size, 0), CGRectMake(200, 0, 100, 30)),
		"the last segment takes the rounding remainder so it reaches the right edge");

	return outcome;
}

TGTestOutcome TGSegmentedMetricsTestScopePlatesSitInsetSixWithNoGaps(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	CGSize size = CGSizeMake(320, 30);
	TGTestExpectTrue(&outcome,
		CGRectEqualToRect(TGSegmentedSegmentFrame(TGSegmentedStyleScopePlates, 0, 2, size, 6), CGRectMake(6, 0, 154, 30)),
		"the first scope plate starts 6 points in and takes half of the 308 points between the insets");
	TGTestExpectTrue(&outcome,
		CGRectEqualToRect(TGSegmentedSegmentFrame(TGSegmentedStyleScopePlates, 1, 2, size, 6), CGRectMake(160, 0, 154, 30)),
		"the second plate starts where the first ends, with no gap between them");

	return outcome;
}

TGTestOutcome TGSegmentedMetricsTestPillTabsKeepSixPointGaps(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	CGSize size = CGSizeMake(320, 27);
	TGTestExpectTrue(&outcome,
		CGRectEqualToRect(TGSegmentedSegmentFrame(TGSegmentedStylePillTabs, 0, 3, size, 6), CGRectMake(6, 0, 98, 27)),
		"the first tab starts 6 points in, with 98 points out of the 296 left after three 6 point gaps");
	TGTestExpectTrue(&outcome,
		CGRectEqualToRect(TGSegmentedSegmentFrame(TGSegmentedStylePillTabs, 1, 3, size, 6), CGRectMake(110, 0, 98, 27)),
		"the second tab starts 6 points after the first");
	TGTestExpectTrue(&outcome,
		CGRectEqualToRect(TGSegmentedSegmentFrame(TGSegmentedStylePillTabs, 2, 3, size, 6), CGRectMake(214, 0, 100, 27)),
		"the last tab takes the rounding remainder up to the 6 point inset on the right");

	return outcome;
}

TGTestOutcome TGSegmentedMetricsTestControlHeights(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectEqualDouble(&outcome, TGSegmentedControlHeight(TGSegmentedStyleButtonGroup), 30, 0.0001,
		"the button group is 30 points high, as in the original");
	TGTestExpectEqualDouble(&outcome, TGSegmentedControlHeight(TGSegmentedStyleScopePlates), 30, 0.0001,
		"the scope plates are 30 points high, as in the original search bar");
	TGTestExpectEqualDouble(&outcome, TGSegmentedControlHeight(TGSegmentedStylePillTabs), 27, 0.0001,
		"the pill tabs are 27 points high, 36 less the 9 the original strip took");

	return outcome;
}

TGTestOutcome TGSegmentedMetricsTestBarFrames(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectEqualDouble(&outcome, TGSegmentedBarHeight(TGSegmentedStyleButtonGroup), 44, 0.0001,
		"the button group bar is 44 points high, as the profile and member bars were");
	TGTestExpectEqualDouble(&outcome, TGSegmentedBarHeight(TGSegmentedStyleScopePlates), 44, 0.0001,
		"the scope bar is 44 points high, as the search and saved scope bars were");
	TGTestExpectEqualDouble(&outcome, TGSegmentedBarHeight(TGSegmentedStylePillTabs), 36, 0.0001,
		"the pill strip is 36 points high, as the stars tab strip was");
	TGTestExpectTrue(&outcome, CGRectEqualToRect(TGSegmentedControlFrame(TGSegmentedStyleButtonGroup, 320), CGRectMake(0, 7, 320, 30)),
		"the button group sits 7 points down in its 44 point bar");
	TGTestExpectTrue(&outcome, CGRectEqualToRect(TGSegmentedControlFrame(TGSegmentedStylePillTabs, 320), CGRectMake(0, 4, 320, 27)),
		"the pill tabs sit 4 points down in their 36 point strip");

	return outcome;
}
