#ifndef TG_HOST_TESTS_COLD_START_SHIM_H
#define TG_HOST_TESTS_COLD_START_SHIM_H

#import <CoreGraphics/CoreGraphics.h>

@class NSString;
@class UIFont;

CGSize TGColdStartExpectedSize(NSString *text, UIFont *font);
CGSize TGColdStartFreshMeasure(NSString *text, UIFont *font, CGSize limit,
	NSLineBreakMode mode, NSInteger maxLines);

#endif
