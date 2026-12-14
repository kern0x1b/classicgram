#import "TGListBackground.h"

UIColor *TGGroupedListBackgroundWith(UIImage *pattern, UIColor *fallback) {
	static UIImage *tiledFrom = nil;
	static UIColor *background = nil;
	if (!pattern)
		return fallback;
	if (pattern != tiledFrom || !background) {
		tiledFrom = pattern;
		background = [UIColor colorWithPatternImage:pattern];
	}
	return background;
}
