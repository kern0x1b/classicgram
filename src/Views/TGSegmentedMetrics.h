#import <UIKit/UIKit.h>

typedef NS_ENUM(NSInteger, TGSegmentedStyle) {
	TGSegmentedStyleButtonGroup,
	TGSegmentedStyleScopePlates,
	TGSegmentedStylePillTabs
};

CGFloat TGSegmentedControlHeight(TGSegmentedStyle style);
CGSize TGSegmentedGroupNaturalSize(NSUInteger segmentCount);
CGRect TGSegmentedSegmentFrame(TGSegmentedStyle style, NSUInteger index, NSUInteger segmentCount, CGSize size, CGFloat inset);
CGRect TGSegmentedDividerFrame(TGSegmentedStyle style, NSUInteger index, NSUInteger segmentCount, CGSize size, CGFloat inset);
