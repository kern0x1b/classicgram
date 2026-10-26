#import "TGWallpaperRowText.h"
#import "TGLocalization.h"
#import "TGStrings.h"

NSString *TGWallpaperKindOfBackground(NSDictionary *background) {
	NSString *kind = [background isKindOfClass:[NSDictionary class]] && [background[@"kind"] isKindOfClass:[NSString class]]
		? background[@"kind"]
		: nil;
	return kind.length ? kind : @"wallpaper";
}

NSString *TGWallpaperColourWord(NSDictionary *background) {
	NSNumber *top = background[@"topColor"];
	NSNumber *bottom = background[@"bottomColor"];
	if (![top isKindOfClass:[NSNumber class]])
		return nil;
	unsigned int topValue = [top unsignedIntValue] & 0xffffffu;
	if (![bottom isKindOfClass:[NSNumber class]] || ([bottom unsignedIntValue] & 0xffffffu) == topValue)
		return [NSString stringWithFormat:@"#%06X", topValue];
	return [NSString stringWithFormat:@"#%06X to #%06X", topValue,
		[bottom unsignedIntValue] & 0xffffffu];
}

NSString *TGWallpaperTitleForBackground(NSDictionary *background, NSInteger index) {
	NSString *kind = TGWallpaperKindOfBackground(background);
	if ([kind isEqualToString:@"fill"]) {
		NSNumber *top = background[@"topColor"];
		NSNumber *bottom = background[@"bottomColor"];
		BOOL gradient = [top isKindOfClass:[NSNumber class]] && [bottom isKindOfClass:[NSNumber class]] && [top unsignedIntValue] != [bottom unsignedIntValue];
		return gradient ? TGStr_Wallpaper_Gradient() : TGStr_Wallpaper_SolidColourLowercase();
	}
	if ([kind isEqualToString:@"theme"])
		return TGStr_Wallpaper_ChatTheme();
	if ([kind isEqualToString:@"pattern"])
		return TGStr_Wallpaper_PatternNumbered((long)(index + 1));
	return TGStr_Wallpaper_PhotographNumbered((long)(index + 1));
}

NSString *TGWallpaperDetailForBackground(NSDictionary *background) {
	NSString *kind = TGWallpaperKindOfBackground(background);
	NSMutableArray *parts = [NSMutableArray array];
	NSString *colours = TGWallpaperColourWord(background);
	if ([kind isEqualToString:@"wallpaper"])
		[parts addObject:TGStr_Wallpaper_DetailPhoto()];
	if (colours.length)
		[parts addObject:colours];
	if ([background[@"isBlurred"] boolValue])
		[parts addObject:TGStr_Wallpaper_DetailBlurred()];
	if ([background[@"isMoving"] boolValue])
		[parts addObject:TGStr_Wallpaper_DetailMoving()];
	if ([background[@"isDefault"] boolValue])
		[parts addObject:TGStr_Wallpaper_DetailBuiltIn()];
	return [parts componentsJoinedByString:@", "];
}
