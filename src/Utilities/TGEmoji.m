#import "TGEmoji.h"
#import "TGEmojiPlaceholder.h"
#import "TGEmojiSubstitution.h"
#import "TGRichText.h"

#import <CoreText/CoreText.h>

static const CGFloat kTGEmojiUnboundedWidth = 100000.0f;

static CTFontRef TGEmojiSystemFont(void) {
	static CTFontRef font = NULL;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		CTFontRef candidate = CTFontCreateWithName(CFSTR("AppleColorEmoji"), 16.0f, NULL);
		if (!candidate)
			return;

		NSString *family = CFBridgingRelease(CTFontCopyFamilyName(candidate));
		unichar probe[2];
		CGGlyph glyphs[2] = {0, 0};
		NSInteger count = TGEmojiAppendScalar(0x1F604, probe);
		CTFontGetGlyphsForCharacters(candidate, probe, glyphs, (CFIndex)count);
		BOOL usable = [family rangeOfString:@"Emoji"].location != NSNotFound && glyphs[0] != 0;
		if (!usable) {
			CFRelease(candidate);
			return;
		}
		font = candidate;
	});
	return font;
}

UIFont *TGEmojiFontOfSize(CGFloat size) {
	if (size < 1.0f)
		size = 1.0f;
	if (!TGEmojiSystemFont())
		return [UIFont systemFontOfSize:size];
	return [UIFont fontWithName:@"AppleColorEmoji" size:size] ?: [UIFont systemFontOfSize:size];
}

static NSCache *TGEmojiDrawsCache(BOOL pair) {
	static NSCache *caches[2] = {nil, nil};
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		caches[0] = [[NSCache alloc] init];
		caches[1] = [[NSCache alloc] init];
	});
	return caches[pair ? 1 : 0];
}

static BOOL TGEmojiSystemDrawsScalar(UTF32Char code) {
	CTFontRef font = TGEmojiSystemFont();
	if (!font)
		return NO;

	NSCache *cache = TGEmojiDrawsCache(NO);
	NSNumber *slot = [NSNumber numberWithUnsignedInt:code];
	NSNumber *known = [cache objectForKey:slot];
	if (known)
		return [known boolValue];

	unichar units[2];
	CGGlyph glyphs[2] = {0, 0};
	NSInteger count = TGEmojiAppendScalar(code, units);
	CTFontGetGlyphsForCharacters(font, units, glyphs, (CFIndex)count);
	BOOL drawn = glyphs[0] != 0;
	[cache setObject:[NSNumber numberWithBool:drawn] forKey:slot];
	return drawn;
}

static BOOL TGEmojiSystemDrawsPair(UTF32Char first, UTF32Char second) {
	CTFontRef font = TGEmojiSystemFont();
	if (!font)
		return NO;

	NSCache *cache = TGEmojiDrawsCache(YES);
	NSNumber *slot = [NSNumber numberWithUnsignedLongLong:
			((unsigned long long)first << 32) | second];
	NSNumber *known = [cache objectForKey:slot];
	if (known)
		return [known boolValue];

	unichar units[4];
	NSInteger count = TGEmojiAppendScalar(first, units);
	count += TGEmojiAppendScalar(second, units + count);
	NSString *text = [NSString stringWithCharacters:units length:count];
	NSString *fontKey = (__bridge NSString *)kCTFontAttributeName;
	NSDictionary *attributes = [NSDictionary dictionaryWithObject:(__bridge id)font forKey:fontKey];
	NSAttributedString *bareString = [NSAttributedString alloc];
	NSAttributedString *string = [bareString initWithString:text
												 attributes:attributes];
	CTLineRef line = CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)string);
	CFIndex glyphs = line ? CTLineGetGlyphCount(line) : 2;
	if (line)
		CFRelease(line);

	BOOL drawn = glyphs == 1;
	[cache setObject:[NSNumber numberWithBool:drawn] forKey:slot];
	return drawn;
}


static NSDictionary *TGEmojiPlainAttributes(UIFont *font, UIColor *colour) {
	id ctFont = CFBridgingRelease(CTFontCreateWithName(
		(__bridge CFStringRef)font.fontName, font.pointSize, NULL));
	UIColor *ink = colour ?: [UIColor blackColor];
	return [NSDictionary dictionaryWithObjectsAndKeys:
			ctFont, (__bridge NSString *)kCTFontAttributeName,
		(__bridge id)ink.CGColor, (__bridge NSString *)kCTForegroundColorAttributeName,
		nil];
}

static NSDictionary *TGEmojiRunAttributes(NSDictionary *source, UIFont *font,
	UIColor *colour) {
	UIFont *runFont = font;
	id fontValue = [source objectForKey:NSFontAttributeName];
	if ([fontValue isKindOfClass:UIFont.class])
		runFont = fontValue;
	UIColor *runColour = colour;
	id colourValue = [source objectForKey:NSForegroundColorAttributeName];
	if ([colourValue isKindOfClass:UIColor.class])
		runColour = colourValue;
	return TGEmojiPlainAttributes(runFont ?: font, runColour ?: colour);
}

static NSAttributedString *TGEmojiCoreTextString(NSAttributedString *styled,
	UIFont *font, UIColor *colour) {
	if (!styled.length)
		return nil;
	NSMutableAttributedString *out =
		[[NSMutableAttributedString alloc] initWithString:styled.string];
	NSInteger index = 0;
	NSInteger length = styled.length;
	while (index < length) {
		NSRange range = NSMakeRange(index, 0);
		NSDictionary *attributes = [styled attributesAtIndex:index effectiveRange:&range];
		if (range.length == 0)
			range = NSMakeRange(index, 1);
		[out setAttributes:TGEmojiRunAttributes(attributes, font, colour) range:range];
		index = NSMaxRange(range);
	}
	return out;
}

static void TGEmojiAppendPlain(NSMutableAttributedString *target, NSString *text,
	NSAttributedString *styled,
	NSUInteger from, NSUInteger to, NSDictionary *attributes) {
	if (to <= from)
		return;
	NSRange range = NSMakeRange(from, to - from);
	if (styled && NSMaxRange(range) <= styled.length) {
		[target appendAttributedString:[styled attributedSubstringFromRange:range]];
		return;
	}
	NSString *piece = [text substringWithRange:range];
	NSAttributedString *barePiece = [NSAttributedString alloc];
	NSAttributedString *chunk = [barePiece initWithString:piece
											   attributes:attributes];
	[target appendAttributedString:chunk];
}


TGEmojiGlyphs *TGEmojiSystemGlyphs(void) {
	static TGEmojiGlyphs *glyphs = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		glyphs = [TGEmojiGlyphs glyphsWithFontAvailable:TGEmojiSystemFont() != NULL
			draws:^BOOL(const UTF32Char *scalars, NSInteger count) {
				return count == 2
					? TGEmojiSystemDrawsPair(scalars[0], scalars[1])
					: TGEmojiSystemDrawsScalar(scalars[0]);
			}
			hasImage:^BOOL(NSString *key) {
				return TGEmojiHasImage(key);
			}];
	});
	return glyphs;
}

static BOOL TGEmojiWalk(NSString *text, UIFont *font, UIColor *colour,
	NSAttributedString *styled, NSMutableArray *paragraphs, TGEmojiGlyphs *glyphs) {
	NSInteger length = text.length;
	if (!length)
		return NO;

	unichar stackUnits[256];
	unichar *units = length <= 256 ? stackUnits : malloc(length * sizeof(unichar));
	if (!units)
		return NO;
	[text getCharacters:units range:NSMakeRange(0, length)];

	NSDictionary *plain = paragraphs ? TGEmojiPlainAttributes(font, colour) : nil;
	NSMutableAttributedString *current = paragraphs
		? [[NSMutableAttributedString alloc] init]
		: nil;
	NSInteger run = 0;
	BOOL changed = NO;

	NSInteger i = 0;
	while (i < length) {
		unichar high = units[i];
		UTF32Char code = high;
		NSInteger size = 1;
		if (high >= 0xD800 && high <= 0xDBFF && i + 1 < length &&
			units[i + 1] >= 0xDC00 && units[i + 1] <= 0xDFFF) {
			code = ((UTF32Char)(high - 0xD800) << 10) +
				(units[i + 1] - 0xDC00) + 0x10000;
			size = 2;
		}

		if (high == '\n') {
			if (paragraphs) {
				TGEmojiAppendPlain(current, text, styled, run, i, plain);
				[paragraphs addObject:current];
				current = [[NSMutableAttributedString alloc] init];
			}
			i += 1;
			run = i;
			continue;
		}

		NSInteger consumed = 0;
		BOOL replaceable = NO;
		NSString *key = TGEmojiMatchAt(units, length, i, size, code, &consumed, &replaceable, glyphs);
		if (!key) {
			i = consumed;
			continue;
		}

		changed = YES;
		if (!paragraphs)
			break;

		TGEmojiAppendPlain(current, text, styled, run, i, plain);
		if (replaceable) {
			NSDictionary *base = plain;
			if (styled && i < styled.length)
				base = [styled attributesAtIndex:i effectiveRange:NULL];
			NSAttributedString *slot = TGEmojiPlaceholder(key, font, base);
			if (slot)
				[current appendAttributedString:slot];
		}
		i = consumed;
		run = i;
	}

	if (paragraphs) {
		if (changed) {
			TGEmojiAppendPlain(current, text, styled, run, length, plain);
			[paragraphs addObject:current];
		} else {
			[paragraphs removeAllObjects];
		}
	}

	if (units != stackUnits)
		free(units);
	return changed;
}


BOOL TGEmojiTextNeedsSubstitution(NSString *text) {
	if (!text.length)
		return NO;
	if (!TGEmojiTextCarriesSymbols(text))
		return NO;
	return TGEmojiWalk(text, nil, nil, nil, nil, TGEmojiSystemGlyphs());
}

static NSArray *TGEmojiBuildLines(NSArray *paragraphs, NSDictionary *plain, CGFloat limit,
	NSInteger maxLines, CGFloat *widest) {
	NSMutableArray *lines = [NSMutableArray array];
	CGFloat maxWidth = 0;
	if (limit < 1 || limit > kTGEmojiUnboundedWidth)
		limit = kTGEmojiUnboundedWidth;

	NSAttributedString *bareDots = [NSAttributedString alloc];
	NSAttributedString *dots = [bareDots initWithString:@"…"
											 attributes:plain];

	for (NSAttributedString *paragraph in paragraphs) {
		if (maxLines > 0 && (NSInteger)lines.count >= maxLines)
			break;

		CFIndex length = (CFIndex)paragraph.length;
		if (length == 0) {
			CTLineRef empty = CTLineCreateWithAttributedString(
				(__bridge CFAttributedStringRef)paragraph);
			if (empty)
				[lines addObject:CFBridgingRelease(empty)];
			continue;
		}

		CTTypesetterRef setter = CTTypesetterCreateWithAttributedString(
			(__bridge CFAttributedStringRef)paragraph);
		if (!setter)
			continue;

		CFIndex start = 0;
		while (start < length) {
			BOOL lastAllowed = maxLines > 0 && (NSInteger)lines.count == maxLines - 1;
			CTLineRef line = NULL;

			if (lastAllowed) {
				CTLineRef whole = CTTypesetterCreateLine(setter,
					CFRangeMake(start, length - start));
				CTLineRef token = CTLineCreateWithAttributedString(
					(__bridge CFAttributedStringRef)dots);
				if (whole)
					line = CTLineCreateTruncatedLine(whole, limit,
						kCTLineTruncationEnd, token);
				if (!line && whole)
					line = (CTLineRef)CFRetain(whole);
				if (whole)
					CFRelease(whole);
				if (token)
					CFRelease(token);
				start = length;
			} else {
				CFIndex count = CTTypesetterSuggestLineBreak(setter, start, limit);
				if (count < 1)
					break;
				line = CTTypesetterCreateLine(setter, CFRangeMake(start, count));
				start += count;
			}

			if (!line)
				break;
			CGFloat width = (CGFloat)CTLineGetTypographicBounds(line, NULL, NULL, NULL);
			if (width > maxWidth)
				maxWidth = width;
			[lines addObject:CFBridgingRelease(line)];

			if (maxLines > 0 && (NSInteger)lines.count >= maxLines)
				break;
		}
		CFRelease(setter);
	}

	if (widest)
		*widest = maxWidth;
	return lines;
}

static CGSize TGEmojiMeasure(NSString *text, UIFont *font, CGSize limit,
	NSLineBreakMode mode, NSInteger maxLines) {
	NSMutableArray *paragraphs = nil;
	BOOL carriesSymbols = text.length && TGEmojiTextCarriesSymbols(text);
	if (carriesSymbols) {
		paragraphs = [NSMutableArray array];
		if (!TGEmojiWalk(text, font, [UIColor blackColor], nil, paragraphs, TGEmojiSystemGlyphs()))
			paragraphs = nil;
	}
	if (!paragraphs.count)
		return [text sizeWithFont:font constrainedToSize:limit lineBreakMode:mode];

	CGFloat widest = 0;
	NSDictionary *plain = TGEmojiPlainAttributes(font, [UIColor blackColor]);
	NSArray *lines = TGEmojiBuildLines(paragraphs, plain, limit.width, maxLines, &widest);
		CGFloat height = lines.count * font.lineHeight;
	if (limit.width > 0 && widest > limit.width)
		widest = limit.width;
	if (limit.height > 0 && height > limit.height)
		height = limit.height;
	return CGSizeMake(ceil(widest), ceil(height));
}

static unsigned long long TGEmojiMeasureKey(NSString *text, UIFont *font, CGSize limit,
	NSLineBreakMode mode, NSInteger maxLines) {
	unsigned long long key = 1469598103934665603ULL;
	unsigned long long parts[8];
	parts[0] = (unsigned long long)[text hash];
	parts[1] = (unsigned long long)text.length;
	parts[2] = (unsigned long long)[font.fontName hash];
	parts[3] = (unsigned long long)(long long)(font.pointSize * 16.0f);
	parts[4] = (unsigned long long)(long long)(limit.width * 16.0f);
	parts[5] = (unsigned long long)(long long)(limit.height * 16.0f);
	parts[6] = (unsigned long long)mode;
	parts[7] = (unsigned long long)maxLines;
	for (NSInteger i = 0; i < 8; i++)
		key = (key ^ parts[i]) * 1099511628211ULL;
	return key;
}

CGSize TGEmojiTextSize(NSString *text, UIFont *font, CGSize limit,
	NSLineBreakMode mode, NSInteger maxLines) {
	if (!text.length)
		return CGSizeZero;

	static NSCache *measured = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		measured = [[NSCache alloc] init];
		[measured setCountLimit:512];
	});

	NSNumber *key = @(TGEmojiMeasureKey(text, font, limit, mode, maxLines));
	NSArray *hit = [measured objectForKey:key];
	if (hit.count == 2 && (hit[0] == text || [hit[0] isEqualToString:text]))
		return [hit[1] CGSizeValue];

	CGSize size = TGEmojiMeasure(text, font, limit, mode, maxLines);
	[measured setObject:@[ text, [NSValue valueWithCGSize:size] ] forKey:key];
	return size;
}

CGSize TGEmojiTextSizeUncached(NSString *text, UIFont *font, CGSize limit,
	NSLineBreakMode mode, NSInteger maxLines) {
	if (!text.length)
		return CGSizeZero;
	return TGEmojiMeasure(text, font, limit, mode, maxLines);
}


static void TGEmojiDrawLines(NSArray *lines, UIFont *font, CGRect rect,
	NSTextAlignment alignment) {
	CGContextRef context = UIGraphicsGetCurrentContext();
	if (!context || !lines.count)
		return;

	CGFloat lineHeight = font.lineHeight;
	CGFloat total = lines.count * lineHeight;
	CGFloat top = rect.origin.y + floor((rect.size.height - total) / 2);
	if (top < rect.origin.y)
		top = rect.origin.y;

	CGContextSaveGState(context);
	CGContextSetInterpolationQuality(context, kCGInterpolationHigh);
	CGContextTranslateCTM(context, 0, rect.origin.y + rect.size.height);
	CGContextScaleCTM(context, 1, -1);
	CGContextSetTextMatrix(context, CGAffineTransformIdentity);
	CGFloat base = rect.origin.y + rect.size.height;

	for (NSInteger index = 0; index < lines.count; index++) {
		CTLineRef line = (__bridge CTLineRef)[lines objectAtIndex:index];
		CGFloat width = (CGFloat)CTLineGetTypographicBounds(line, NULL, NULL, NULL);
		CGFloat x = rect.origin.x;
		if (alignment == NSTextAlignmentCenter)
			x += floor((rect.size.width - width) / 2);
		else if (alignment == NSTextAlignmentRight)
			x += rect.size.width - width;
		if (x < rect.origin.x)
			x = rect.origin.x;

		CGFloat baseline = base - (top + index * lineHeight + font.ascender);
		CGContextSetTextPosition(context, x, baseline);
		CTLineDraw(line, context);
		TGEmojiDrawImagesInLine(line, x, baseline);
	}

	CGContextRestoreGState(context);
}

void TGEmojiTextDraw(NSString *text, UIFont *font, UIColor *colour, CGRect rect,
	NSTextAlignment alignment, NSInteger maxLines) {
	CGContextRef context = UIGraphicsGetCurrentContext();
	if (!context || rect.size.width < 1 || rect.size.height < 1)
		return;

	NSMutableArray *paragraphs = [NSMutableArray array];
	if (!TGEmojiWalk(text, font, colour, nil, paragraphs, TGEmojiSystemGlyphs()) || !paragraphs.count) {
		[colour set];
		[text drawInRect:rect withFont:font lineBreakMode:NSLineBreakByWordWrapping];
		return;
	}

	CGFloat widest = 0;
	NSDictionary *plain = TGEmojiPlainAttributes(font, colour);
	NSArray *lines = TGEmojiBuildLines(paragraphs, plain, rect.size.width, maxLines, &widest);
	TGEmojiDrawLines(lines, font, rect, alignment);
}

BOOL TGEmojiAttributedDraw(NSAttributedString *styled, UIFont *font, UIColor *colour,
	CGRect rect, NSTextAlignment alignment, NSInteger maxLines) {
	CGContextRef context = UIGraphicsGetCurrentContext();
	if (!context || !styled.length || rect.size.width < 1 || rect.size.height < 1)
		return NO;

	NSAttributedString *coreText = TGEmojiCoreTextString(styled, font, colour);
	NSMutableArray *paragraphs = [NSMutableArray array];
	if (!TGEmojiWalk(styled.string, font, colour, coreText, paragraphs, TGEmojiSystemGlyphs()) || !paragraphs.count)
		return NO;

	CGFloat widest = 0;
	NSDictionary *plain = TGEmojiPlainAttributes(font, colour);
	NSArray *lines = TGEmojiBuildLines(paragraphs, plain, rect.size.width, maxLines, &widest);
	if (!lines.count)
		return NO;

	TGEmojiDrawLines(lines, font, rect, alignment);
	return YES;
}

static UTF32Char TGEmojiFirstScalar(NSString *sample) {
	if (!sample.length)
		return 0;
	unichar high = [sample characterAtIndex:0];
	if (high >= 0xD800 && high <= 0xDBFF && sample.length > 1)
		return ((UTF32Char)(high - 0xD800) << 10) +
			([sample characterAtIndex:1] - 0xDC00) + 0x10000;
	return high;
}

static NSString *TGEmojiProbeVerdict(NSString *sample) {
	NSAttributedString *source = [[NSAttributedString alloc] initWithString:sample];
	if (TGEmojiSubstituteInString(source, TGEmojiSystemGlyphs()))
		return @"atlas";
	return TGEmojiSystemDrawsScalar(TGEmojiFirstScalar(sample)) ? @"font" : @"MISSING";
}

void TGEmojiLogHealthOnce(void) {
	static BOOL logged = NO;
	if (logged)
		return;
	logged = YES;

	NSInteger substituted = (unsigned)TGEmojiPlaceholdersBuilt();
	NSInteger drawn = (unsigned)TGEmojiImagesDrawn();

	CTFontRef font = TGEmojiSystemFont();
	NSString *face = font ? CFBridgingRelease(CTFontCopyFullName(font)) : nil;
	NSString *directory = TGEmojiDirectory();
	NSUInteger atlas = [[[NSFileManager defaultManager]
		contentsOfDirectoryAtPath:directory
							error:NULL] count];

	NSString *plain = TGEmojiProbeVerdict(@"\U0001F604");
	NSString *zwj = TGEmojiProbeVerdict(
		@"\U0001F468‍\U0001F469‍\U0001F467‍\U0001F466");
	NSString *tone = TGEmojiProbeVerdict(@"\U0001F44D\U0001F3FD");
	NSString *flag = TGEmojiProbeVerdict(@"\U0001F1FA\U0001F1E6");

	NSLog(@"[emoji] font=%@ atlas=%u substituted=%ld drawn=%ld "
		  @"plain=%@ zwj=%@ tone=%@ flag=%@",
		face ?: @"UNRESOLVED", (unsigned)atlas, (long)substituted, (long)drawn,
		plain, zwj, tone, flag);

	if (!font)
		NSLog(@"[emoji] BROKEN: AppleColorEmoji did not resolve, so every glyph "
			  @"now depends on the %u-image atlas at %@",
			(unsigned)atlas, directory);
	if (!atlas)
		NSLog(@"[emoji] BROKEN: no emoji atlas in the bundle at %@", directory);
	if ([plain isEqualToString:@"MISSING"] || [zwj isEqualToString:@"MISSING"] ||
		[tone isEqualToString:@"MISSING"] || [flag isEqualToString:@"MISSING"])
		NSLog(@"[emoji] BROKEN: the substitution path draws nothing for a probe "
			  @"(plain=%@ zwj=%@ tone=%@ flag=%@)",
			plain, zwj, tone, flag);
}

@implementation TGEmojiLabel

- (NSAttributedString *)emojiStyledText {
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
		[self.richLayout drawInRect:self.bounds];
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
