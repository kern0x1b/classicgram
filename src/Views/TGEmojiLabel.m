#import "TGEmojiLabel.h"
#import "TGRichTextRenderer.h"
#import "TGEmoji.h"
#import "TGRichText.h"

@implementation TGEmojiLabel

- (NSAttributedString *)emojiStyledText {
	if (![self respondsToSelector:@selector(attributedText)])
		return nil;
	NSAttributedString *styled = self.attributedText;
	if (!styled.length)
		return nil;
	NSRange run = NSMakeRange(0, 0);
	[styled attributesAtIndex:0
		longestEffectiveRange:&run
					  inRange:NSMakeRange(0, styled.length)];
	return run.length < styled.length ? styled : nil;
}

- (NSString *)emojiPlainText {
	NSString *text = self.text;
	if (text.length)
		return text;
	return [self emojiStyledText].string;
}

- (void)setRichLayout:(TGRichTextLayout *)richLayout {
	if (_richLayout == richLayout)
		return;
	_richLayout = richLayout;
	[self setNeedsDisplay];
}

- (void)drawTextInRect:(CGRect)rect {
	[self drawEmojiTextInRect:rect];
}

- (void)drawEmojiTextInRect:(CGRect)rect {
	if (self.richLayout) {
		[[TGRichTextRenderer rendererWithLayout:self.richLayout] drawInRect:self.bounds];
		TGEmojiLogHealthOnce();
		return;
	}

	NSString *text = [self emojiPlainText];
	if (!TGEmojiTextNeedsSubstitution(text)) {
		[super drawTextInRect:rect];
		TGEmojiLogHealthOnce();
		return;
	}

	UIColor *ink = self.highlighted && self.highlightedTextColor
		? self.highlightedTextColor
		: self.textColor;
	CGContextRef context = UIGraphicsGetCurrentContext();
	if (context)
		CGContextSaveGState(context);
	if (context && self.shadowColor)
		CGContextSetShadowWithColor(context, self.shadowOffset, 0, self.shadowColor.CGColor);

	NSAttributedString *styled = [self emojiStyledText];
	BOOL drawn = styled && TGEmojiAttributedDraw(styled, self.font, ink ?: [UIColor blackColor], self.bounds, self.textAlignment, self.numberOfLines);
	if (!drawn)
		TGEmojiTextDraw(text, self.font, ink ?: [UIColor blackColor], self.bounds,
			self.textAlignment, self.numberOfLines);

	if (context)
		CGContextRestoreGState(context);
	TGEmojiLogHealthOnce();
}

- (CGSize)sizeThatFits:(CGSize)size {
	if (self.richLayout)
		return self.richLayout.size;
	NSString *text = [self emojiPlainText];
	if (!TGEmojiTextNeedsSubstitution(text))
		return [super sizeThatFits:size];
	return TGEmojiTextSize(text, self.font, size, self.lineBreakMode,
		self.numberOfLines);
}

@end
