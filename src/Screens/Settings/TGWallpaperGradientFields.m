#import "TGWallpaperGradientFields.h"

NSString *TGWallpaperGradientIdentifier(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

NSString *TGWallpaperGradientTitle(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

NSInteger TGWallpaperGradientTop(id value) {
	return [value isKindOfClass:[NSNumber class]] ? [value integerValue] : 0;
}

NSInteger TGWallpaperGradientBottom(id value) {
	return [value isKindOfClass:[NSNumber class]] ? [value integerValue] : 0;
}
