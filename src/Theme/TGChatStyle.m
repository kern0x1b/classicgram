#import "TGChatStyle.h"
#import "TGTheme.h"

BOOL TGChatIsPad(void) {
	static BOOL pad = NO;
	static BOOL known = NO;
	if (!known) {
		known = YES;
		pad = (UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad);
	}
	return pad;
}

CGFloat TGMessageBaseFontSize(void) {
	CGFloat size = [TGTheme shared].messageFontSize;
	return size > 0 ? size : 16.0f;
}

UIColor *TGMessageBodyColour(void) {
	static UIColor *colour = nil;
	if (!colour)
		colour = [UIColor colorWithRed:20 / 255.0f green:22 / 255.0f
								  blue:23 / 255.0f
								 alpha:1.0f];
	return colour;
}

UIColor *TGMessageLinkColour(void) {
	static UIColor *colour = nil;
	if (!colour)
		colour = [UIColor colorWithRed:0x00 / 255.0f green:0x4b / 255.0f
								  blue:0xad / 255.0f
								 alpha:1.0f];
	return colour;
}

UIColor *TGSystemPlateColour(void) {
	static UIColor *colour = nil;
	if (!colour)
		colour = [UIColor colorWithRed:70 / 255.0f green:99 / 255.0f
								  blue:126 / 255.0f
								 alpha:0.4f];
	return colour;
}
