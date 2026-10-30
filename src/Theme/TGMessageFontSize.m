#import "TGMessageFontSize.h"
#import "TGPreferenceFaultNotice.h"
#import "TGPreferences.h"
#import "TGStrings.h"

@implementation TGMessageFontSize

+ (NSArray *)sizes {
	return @[ @14.0f, @15.0f, @16.0f, @17.0f, @19.0f, @23.0f, @26.0f ];
}

+ (CGFloat)defaultSize {
	return 16.0f;
}

+ (CGFloat)storedSize {
	NSError *error = nil;
	double size = [TGPreferences messageFontSizeWithError:&error];
	if (!error)
		return (CGFloat)size;
	if ([TGPreferences resetMessageFontSizeAfterFault:error])
		[TGPreferenceFaultNotice reportResetOfSetting:TGStr_ChatSettings_TextSize()];
	return (CGFloat)[TGPreferences messageFontSizeWithError:NULL];
}

+ (void)setSize:(CGFloat)size {
	[TGPreferences setMessageFontSize:size];
}

@end
