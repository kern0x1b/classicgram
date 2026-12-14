#import "TGListBackground.h"

UIColor *TGGroupedListBackgroundWith(UIImage *pattern) {
	static UIImage *tiledFrom = nil;
	static UIColor *background = nil;
	if (pattern != tiledFrom || !background) {
		tiledFrom = pattern;
		background = [UIColor colorWithPatternImage:pattern];
	}
	return background;
}
