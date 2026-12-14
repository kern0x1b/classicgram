#import <UIKit/UIKit.h>

@interface TGRichTextPalette : NSObject

@property (nonatomic, strong) UIFont *font;
@property (nonatomic, strong) UIColor *textColour;
@property (nonatomic, strong) UIColor *linkColour;
@property (nonatomic, strong) UIColor *accentColour;
@property (nonatomic, strong) UIColor *codeBackgroundColour;
@property (nonatomic, assign) BOOL underlineLinks;

+ (TGRichTextPalette *)paletteWithFont:(UIFont *)font
								colour:(UIColor *)colour
							linkColour:(UIColor *)linkColour
						  accentColour:(UIColor *)accentColour;

@end
