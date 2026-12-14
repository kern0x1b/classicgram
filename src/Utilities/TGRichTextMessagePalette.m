#import "TGRichTextMessagePalette.h"
#import "TGRichText.h"

static const CGFloat kTGRichTextCodeBackgroundWhite = 0.0f;
static const CGFloat kTGRichTextCodeBackgroundAlpha = 0.07f;

TGRichTextPalette *TGRichTextMessageBodyPalette(UIFont *font, UIColor *ink, UIColor *link, UIColor *accent) {
	TGRichTextPalette *palette = [TGRichTextPalette paletteWithFont:font
															 colour:ink
														 linkColour:link
													   accentColour:accent];
	palette.codeBackgroundColour = [UIColor colorWithWhite:kTGRichTextCodeBackgroundWhite
													 alpha:kTGRichTextCodeBackgroundAlpha];
	return palette;
}
