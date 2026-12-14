#import "UIKit.h"
#import "TGTheme.h"

static UIColor *TGHostThemeColour(NSString *name) {
	static NSMutableDictionary *colours = nil;
	if (!colours)
		colours = [NSMutableDictionary dictionary];
	UIColor *colour = colours[name];
	if (!colour) {
		CGFloat shade = (CGFloat)(name.length % 10) / 10.0f;
		colour = [UIColor colorWithRed:shade green:shade blue:shade alpha:1.0f];
		colours[name] = colour;
	}
	return colour;
}

@implementation TGTheme

+ (TGTheme *)shared {
	static TGTheme *shared = nil;
	if (!shared)
		shared = [[TGTheme alloc] init];
	return shared;
}

- (UIColor *)listBackgroundColour {
	return TGHostThemeColour(@"listBackgroundColour");
}

- (UIColor *)primaryTextColour {
	return TGHostThemeColour(@"primaryTextColour");
}

@end
