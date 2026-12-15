#import <UIKit/UIKit.h>
#import <CoreText/CoreText.h>

BOOL TGEmojiTextNeedsSubstitution(NSString *text);

CGSize TGEmojiTextSize(NSString *text, UIFont *font, CGSize limit,
	NSLineBreakMode mode, NSInteger maxLines);

CGSize TGEmojiTextSizeUncached(NSString *text, UIFont *font, CGSize limit,
	NSLineBreakMode mode, NSInteger maxLines);

void TGEmojiTextDraw(NSString *text, UIFont *font, UIColor *colour, CGRect rect,
	NSTextAlignment alignment, NSInteger maxLines);

@class TGEmojiGlyphs;

TGEmojiGlyphs *TGEmojiSystemGlyphs(void);

void TGEmojiLogHealthOnce(void);

void TGEmojiPurgeImages(void);

UIFont *TGEmojiFontOfSize(CGFloat size);

BOOL TGEmojiAttributedDraw(NSAttributedString *styled, UIFont *font, UIColor *colour,
	CGRect rect, NSTextAlignment alignment, NSInteger maxLines);
