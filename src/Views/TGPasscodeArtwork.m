#import "TGPasscodeArtwork.h"
#import "TGImageRender.h"

static UIFont *TGPasscodeDigitFont(CGFloat size) {
	UIFont *light = [UIFont fontWithName:@"HelveticaNeue-Light" size:size];
	return light ?: [UIFont systemFontOfSize:size];
}

UIImage *TGPasscodeKeyArt(CGSize size, NSString *digit, NSString *letters,
	BOOL highlighted) {
	if (size.width < 1 || size.height < 1)
		return nil;
	UIImage *art = TGRenderImage(size, NO, 0.0f, ^{
		CGContextRef context = UIGraphicsGetCurrentContext();

		CGRect circle = CGRectInset(CGRectMake(0, 0, size.width, size.height), 1.0f, 1.0f);
		if (highlighted) {
			CGContextSetRGBFillColor(context, 1.0f, 1.0f, 1.0f, 0.9f);
			CGContextFillEllipseInRect(context, circle);
		} else {
			CGContextSetRGBFillColor(context, 1.0f, 1.0f, 1.0f, 0.13f);
			CGContextFillEllipseInRect(context, circle);
			CGContextSaveGState(context);
			CGContextAddEllipseInRect(context, CGRectInset(circle, 1.0f, 1.0f));
			CGContextClip(context);
			CGContextSetRGBFillColor(context, 1.0f, 1.0f, 1.0f, 0.09f);
			CGContextFillRect(context, CGRectMake(0, 0, size.width, size.height * 0.45f));
			CGContextRestoreGState(context);
			CGContextSetLineWidth(context, 1.0f);
			CGContextSetRGBStrokeColor(context, 1.0f, 1.0f, 1.0f, 0.38f);
			CGContextStrokeEllipseInRect(context, circle);
		}

		UIColor *ink = highlighted ? [UIColor colorWithWhite:0.09f alpha:1.0f]
								   : [UIColor whiteColor];
		UIFont *digitFont = TGPasscodeDigitFont(floor(size.height * 0.46f));
		UIFont *lettersFont = [UIFont boldSystemFontOfSize:
				MAX(8.0f, floor(size.height * 0.115f))];

		CGFloat digitHeight = digitFont.lineHeight;
		CGFloat lettersHeight = letters.length ? lettersFont.lineHeight : 0.0f;
		CGFloat block = digitHeight + lettersHeight;
		CGFloat top = floor((size.height - block) / 2.0f) - (letters.length ? 1.0f : 0.0f);

		if (!highlighted) {
			CGContextSaveGState(context);
			CGContextSetShadowWithColor(context, CGSizeMake(0, -1), 0,
				[UIColor colorWithWhite:0.0f alpha:0.45f].CGColor);
		}
		[ink set];
		[digit drawInRect:CGRectMake(0, top, size.width, digitHeight)
				 withFont:digitFont
			lineBreakMode:NSLineBreakByClipping
				alignment:NSTextAlignmentCenter];
		if (letters.length)
			[letters drawInRect:CGRectMake(0, top + digitHeight - 2.0f, size.width, lettersHeight)
					   withFont:lettersFont
				  lineBreakMode:NSLineBreakByClipping
					  alignment:NSTextAlignmentCenter];
		if (!highlighted)
			CGContextRestoreGState(context);
	});
	return art;
}

UIImage *TGPasscodeDotArt(CGFloat side, BOOL filled) {
	UIImage *art = TGRenderImage(CGSizeMake(side, side), NO, 0.0f, ^{
		CGContextRef context = UIGraphicsGetCurrentContext();
		CGRect dot = CGRectInset(CGRectMake(0, 0, side, side), 1.0f, 1.0f);
		CGContextSetShadowWithColor(context, CGSizeMake(0, -1), 0,
			[UIColor colorWithWhite:0.0f alpha:0.5f].CGColor);
		if (filled) {
			CGContextSetRGBFillColor(context, 1.0f, 1.0f, 1.0f, 1.0f);
			CGContextFillEllipseInRect(context, dot);
		} else {
			CGContextSetLineWidth(context, 1.0f);
			CGContextSetRGBStrokeColor(context, 1.0f, 1.0f, 1.0f, 0.6f);
			CGContextStrokeEllipseInRect(context, dot);
		}
	});
	return art;
}
