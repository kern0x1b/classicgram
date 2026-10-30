#import "TGStickerCatalogService.h"

NSString *const TGStickerSuggestModeKey = @"TGStickerSuggestMode";

TGStickerSuggestMode TGStickersSuggestMode(void) {
	NSNumber *stored = [[NSUserDefaults standardUserDefaults]
		objectForKey:TGStickerSuggestModeKey];
	if (!stored)
		return TGStickerSuggestModeAll;
	NSInteger value = [stored integerValue];
	if (value < TGStickerSuggestModeAll || value > TGStickerSuggestModeNone)
		return TGStickerSuggestModeAll;
	return (TGStickerSuggestMode)value;
}

@implementation TGStickerCatalogService

@end
