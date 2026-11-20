#import "TGColourFields.h"
#import "TGLocalization.h"
#import "TGStrings.h"

static NSString *TGColourName(NSInteger colorId) {
	if (colorId < 0)
		colorId = 0;
	switch (colorId) {
		case 0: return TGStr_Misc_ColourNameRed();
		case 1: return TGStr_Misc_ColourNameOrange();
		case 2: return TGStr_Misc_ColourNameViolet();
		case 3: return TGStr_Misc_ColourNameGreen();
		case 4: return TGStr_Misc_ColourNameCyan();
		case 5: return TGStr_Misc_ColourNameBlue();
		case 6: return TGStr_Misc_ColourNamePink();
		default: return TGStr_Misc_ColourNumbered((long)(colorId + 1));
	}
}

NSString *TGColourIdentifier(id value) {
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

NSString *TGColourTitle(id value) {
	NSInteger colorId = [value isKindOfClass:[NSNumber class]] ? [value integerValue] : -1;
	return colorId < 0 ? TGStr_Stickers_SuggestNone() : TGColourName(colorId);
}

NSInteger TGColourRgb(id value) {
	return [value isKindOfClass:[NSNumber class]] ? [value integerValue] : -1;
}
