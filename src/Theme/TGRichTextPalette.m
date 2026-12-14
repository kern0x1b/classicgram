#import "TGRichTextPalette.h"

@implementation TGRichTextPalette

+ (TGRichTextPalette *)paletteWithFont:(UIFont *)font
								colour:(UIColor *)colour
							linkColour:(UIColor *)linkColour
						  accentColour:(UIColor *)accentColour {
	TGRichTextPalette *palette = [[TGRichTextPalette alloc] init];
	palette.font = font ?: [UIFont systemFontOfSize:16];
	palette.textColour = colour ?: [UIColor blackColor];
	palette.linkColour = linkColour ?: [UIColor colorWithRed:0x00 / 255.0f green:0x4b / 255.0f blue:0xad / 255.0f alpha:1.0f];
	palette.accentColour = accentColour ?: palette.linkColour;
	palette.codeBackgroundColour = [UIColor colorWithWhite:0.0f alpha:0.06f];
	palette.underlineLinks = YES;
	return palette;
}

@end
