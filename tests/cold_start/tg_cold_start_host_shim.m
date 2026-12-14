#import "tg_cold_start_host_shim.h"
#import "TGEmoji.h"
#import "TGLaunchTiming.h"
#import "UIKit.h"
#import <math.h>

void TGMarkLaunchStage(NSString *stage) {
}

CGSize TGColdStartExpectedSize(NSString *text, UIFont *font) {
	return CGSizeMake(ceil(text.length * font.pointSize * 0.5), ceil(font.lineHeight));
}

CGSize TGColdStartFreshMeasure(NSString *text, UIFont *font, CGSize limit,
	NSLineBreakMode mode, NSInteger maxLines) {
	return TGColdStartExpectedSize(text, font);
}
