#import "TGWallpaperRowText.h"
#import "TDLib.h"
#import "TGAppSettingsBackground.h"
#import "TGLocalization.h"
#import "TGStrings.h"

static BOOL TGWallpaperIsMoving(TDBackground *background) {
	TDBackgroundType *type = background.type;
	if (type.kind == TDBackgroundTypeKindBackgroundTypePattern)
		return ((TDBackgroundTypePattern *)type).isMoving;
	if (type.kind == TDBackgroundTypeKindBackgroundTypeWallpaper)
		return ((TDBackgroundTypeWallpaper *)type).isMoving;
	return NO;
}

NSString * _Nullable TGWallpaperColourWord(TDBackground *background) {
	int32_t top = 0;
	int32_t bottom = 0;
	NSInteger rotation = 0;
	if (!TGASFillEnds(TGASBackgroundFill(background), &top, &bottom, &rotation))
		return nil;
	unsigned int topValue = (unsigned int)top & 0xffffffu;
	unsigned int bottomValue = (unsigned int)bottom & 0xffffffu;
	if (topValue == bottomValue)
		return [NSString stringWithFormat:@"#%06X", topValue];
	return [NSString stringWithFormat:@"#%06X to #%06X", topValue, bottomValue];
}

NSString *TGWallpaperTitleForBackground(TDBackground *background, NSInteger index) {
	TDBackgroundTypeKind kind = background.type.kind;
	if (kind == TDBackgroundTypeKindBackgroundTypeFill) {
		int32_t top = 0;
		int32_t bottom = 0;
		NSInteger rotation = 0;
		BOOL gradient = TGASFillEnds(TGASBackgroundFill(background), &top, &bottom, &rotation) && top != bottom;
		return gradient ? TGStr_Wallpaper_Gradient() : TGStr_Wallpaper_SolidColourLowercase();
	}
	if (kind == TDBackgroundTypeKindBackgroundTypeChatTheme)
		return TGStr_Wallpaper_ChatTheme();
	if (kind == TDBackgroundTypeKindBackgroundTypePattern)
		return TGStr_Wallpaper_PatternNumbered((long)(index + 1));
	return TGStr_Wallpaper_PhotographNumbered((long)(index + 1));
}

NSString *TGWallpaperDetailForBackground(TDBackground *background) {
	TDBackgroundType *type = background.type;
	NSMutableArray *parts = [NSMutableArray array];
	NSString *colours = TGWallpaperColourWord(background);
	BOOL isPhoto = type.kind == TDBackgroundTypeKindBackgroundTypeWallpaper;
	if (isPhoto)
		[parts addObject:TGStr_Wallpaper_DetailPhoto()];
	if (colours.length)
		[parts addObject:colours];
	if (TGASIsBlurred(background))
		[parts addObject:TGStr_Wallpaper_DetailBlurred()];
	if (TGWallpaperIsMoving(background))
		[parts addObject:TGStr_Wallpaper_DetailMoving()];
	if (background.isDefault)
		[parts addObject:TGStr_Wallpaper_DetailBuiltIn()];
	return [parts componentsJoinedByString:@", "];
}
