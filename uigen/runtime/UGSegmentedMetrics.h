#import <UIKit/UIKit.h>

typedef NS_ENUM(NSInteger, UGSegmentedStyle) {
	UGSegmentedStyleButtonGroup,
	UGSegmentedStyleScopePlates,
	UGSegmentedStylePillTabs
};

CGFloat UGSegmentedControlHeight(UGSegmentedStyle style);
CGFloat UGSegmentedBarHeight(UGSegmentedStyle style);
CGRect UGSegmentedControlFrame(UGSegmentedStyle style, CGFloat barWidth);
CGSize UGSegmentedGroupNaturalSize(NSUInteger segmentCount);
CGRect UGSegmentedSegmentFrame(UGSegmentedStyle style, NSUInteger index, NSUInteger segmentCount, CGSize size, CGFloat inset);
CGRect UGSegmentedDividerFrame(UGSegmentedStyle style, NSUInteger index, NSUInteger segmentCount, CGSize size, CGFloat inset);
