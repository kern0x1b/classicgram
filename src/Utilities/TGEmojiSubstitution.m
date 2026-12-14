#import "TGEmojiSubstitution.h"
#import "TGEmojiPlaceholder.h"

#import <CoreText/CoreText.h>

static NSUInteger gTGEmojiImagesDrawn = 0;

@implementation TGEmojiGlyphs {
	BOOL (^_draws)(const UTF32Char *, NSInteger);
	BOOL (^_hasImage)(NSString *);
}

+ (TGEmojiGlyphs *)glyphsWithFontAvailable:(BOOL)fontAvailable
									 draws:(BOOL (^)(const UTF32Char *scalars, NSInteger count))draws
								  hasImage:(BOOL (^)(NSString *key))hasImage {
	TGEmojiGlyphs *glyphs = [[TGEmojiGlyphs alloc] init];
	glyphs->_fontAvailable = fontAvailable;
	glyphs->_draws = [draws copy];
	glyphs->_hasImage = [hasImage copy];
	return glyphs;
}

- (BOOL)drawsScalars:(const UTF32Char *)scalars count:(NSInteger)count {
	return _draws(scalars, count);
}

- (BOOL)hasImageForKey:(NSString *)key {
	return _hasImage(key);
}

@end

static BOOL TGEmojiScalarIsCandidate(UTF32Char code) {
	if (code < 0x2000)
		return NO;
	if (code <= 0x3300)
		return YES;
	if (code >= 0xFE00 && code <= 0xFE0F)
		return YES;
	if (code >= 0x1F000 && code <= 0x1FBFF)
		return YES;
	return code >= 0xE0020 && code <= 0xE007F;
}

static BOOL TGEmojiScalarIsPictographic(UTF32Char code) {
	return code >= 0x1F000 && code <= 0x1FBFF;
}

static BOOL TGEmojiScalarIsInvisible(UTF32Char code) {
	if (code == 0x200D || code == 0xFE0E || code == 0xFE0F)
		return YES;
	if (code >= 0x1F3FB && code <= 0x1F3FF)
		return YES;
	return code >= 0xE0020 && code <= 0xE007F;
}

NSUInteger TGEmojiAppendScalar(UTF32Char code, unichar *units) {
	if (code <= 0xFFFF) {
		units[0] = (unichar)code;
		return 1;
	}
	UTF32Char shifted = code - 0x10000;
	units[0] = (unichar)(0xD800 + (shifted >> 10));
	units[1] = (unichar)(0xDC00 + (shifted & 0x3FF));
	return 2;
}

static NSString *TGEmojiKeyForScalars(const UTF32Char *scalars, NSUInteger count) {
	if (count == 1)
		return [NSString stringWithFormat:@"%x", (unsigned)scalars[0]];
	return [NSString stringWithFormat:@"%x-%x", (unsigned)scalars[0], (unsigned)scalars[1]];
}

NSString *TGEmojiDirectory(void) {
	static NSString *path = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		path = [[[NSBundle mainBundle] resourcePath] stringByAppendingPathComponent:@"emoji"];
	});
	return path;
}

static NSCache *TGEmojiKnownImagesCache(void) {
	static NSCache *known = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		known = [[NSCache alloc] init];
	});
	return known;
}

BOOL TGEmojiHasImage(NSString *key) {
	NSCache *known = TGEmojiKnownImagesCache();

	NSNumber *cached = [known objectForKey:key];
	if (cached)
		return [cached boolValue];

	NSString *path = [[TGEmojiDirectory() stringByAppendingPathComponent:key]
		stringByAppendingPathExtension:@"png"];
	BOOL exists = [[NSFileManager defaultManager] fileExistsAtPath:path];
	[known setObject:[NSNumber numberWithBool:exists] forKey:key];
	return exists;
}

static NSCache *TGEmojiImageCache(void) {
	static NSCache *cache = nil;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		cache = [[NSCache alloc] init];
		[cache setCountLimit:96];
	});
	return cache;
}

void TGEmojiPurgeImages(void) {
	[TGEmojiImageCache() removeAllObjects];
}

static UIImage *TGEmojiImage(NSString *key) {
	NSCache *cache = TGEmojiImageCache();
	UIImage *image = [cache objectForKey:key];
	if (image)
		return image;

	NSString *path = [[TGEmojiDirectory() stringByAppendingPathComponent:key]
		stringByAppendingPathExtension:@"png"];
	image = [UIImage imageWithContentsOfFile:path];
	if (image)
		[cache setObject:image forKey:key];
	return image;
}

static BOOL TGEmojiScalarIsRemovable(UTF32Char code, TGEmojiGlyphs *glyphs) {
	if (TGEmojiScalarIsInvisible(code))
		return YES;
	return glyphs.fontAvailable && TGEmojiScalarIsPictographic(code);
}

NSString *TGEmojiMatchAt(const unichar *units, NSInteger length, NSInteger i, NSInteger size, UTF32Char code, NSInteger *consumed, BOOL *replaceable, TGEmojiGlyphs *glyphs) {
	if (!TGEmojiScalarIsCandidate(code)) {
		*consumed = i + size;
		return nil;
	}

	UTF32Char scalars[2] = {code, 0};
	NSInteger scalarCount = 1;
	NSInteger end = i + size;
	if (code >= 0x1F1E6 && code <= 0x1F1FF && end + 1 < length &&
		units[end] >= 0xD800 && units[end] <= 0xDBFF) {
		UTF32Char next = ((UTF32Char)(units[end] - 0xD800) << 10) +
			(units[end + 1] - 0xDC00) + 0x10000;
		if (next >= 0x1F1E6 && next <= 0x1F1FF) {
			scalars[1] = next;
			scalarCount = 2;
			end += 2;
		}
	}

	NSInteger stop = end;
	while (stop < length &&
		(units[stop] == 0xFE0F || units[stop] == 0xFE0E))
		stop++;
	*consumed = stop;

	if ([glyphs drawsScalars:scalars count:scalarCount])
		return nil;

	NSString *key = TGEmojiKeyForScalars(scalars, scalarCount);
	*replaceable = [glyphs hasImageForKey:key];
	if (!*replaceable && !TGEmojiScalarIsRemovable(code, glyphs))
		return nil;

	return key;
}

BOOL TGEmojiTextCarriesSymbols(NSString *text) {
	CFIndex length = (CFIndex)text.length;
	CFStringInlineBuffer buffer;
	CFStringInitInlineBuffer((__bridge CFStringRef)text, &buffer, CFRangeMake(0, length));
	for (CFIndex i = 0; i < length; i++) {
		if (CFStringGetCharacterFromInlineBuffer(&buffer, i) >= 0x2000)
			return YES;
	}
	return NO;
}

void TGEmojiDrawImagesInLine(CTLineRef line, CGFloat left, CGFloat baseline) {
	CGContextRef context = UIGraphicsGetCurrentContext();
	if (!context || !line)
		return;

	CFArrayRef runs = CTLineGetGlyphRuns(line);
	CFIndex runCount = runs ? CFArrayGetCount(runs) : 0;
	for (CFIndex slot = 0; slot < runCount; slot++) {
		CTRunRef glyphRun = (CTRunRef)CFArrayGetValueAtIndex(runs, slot);
		NSDictionary *attributes = (__bridge NSDictionary *)CTRunGetAttributes(glyphRun);
		NSString *key = [attributes objectForKey:TGEmojiKeyAttribute];
		if (!key)
			continue;

		UIImage *image = TGEmojiImage(key);
		if (!image)
			continue;

		CGPoint position = CGPointZero;
		CTRunGetPositions(glyphRun, CFRangeMake(0, 1), &position);
		CGFloat ascent = 0, descent = 0;
		CGFloat advance = (CGFloat)CTRunGetTypographicBounds(glyphRun,
			CFRangeMake(0, 1), &ascent, &descent, NULL);
		CGRect box = CGRectMake(left + position.x, baseline - descent, advance,
			ascent + descent);
		CGContextDrawImage(context, box, image.CGImage);
		gTGEmojiImagesDrawn++;
	}
}

static void TGEmojiMetricsOfAttributes(NSDictionary *attributes, CGFloat *ascent,
	CGFloat *descent) {
	*ascent = 14.0f;
	*descent = 4.0f;

	id ctFont = [attributes objectForKey:(__bridge NSString *)kCTFontAttributeName];
	if (ctFont) {
		CTFontRef font = (__bridge CTFontRef)ctFont;
		*ascent = CTFontGetAscent(font);
		*descent = CTFontGetDescent(font);
		return;
	}
	id uiFont = [attributes objectForKey:NSFontAttributeName];
	if ([uiFont isKindOfClass:UIFont.class]) {
		*ascent = [uiFont ascender];
		*descent = -[uiFont descender];
	}
}

NSUInteger TGEmojiImagesDrawn(void) {
	return gTGEmojiImagesDrawn;
}

NSAttributedString *TGEmojiSubstituteInString(NSAttributedString *source, TGEmojiGlyphs *glyphs) {
	NSString *text = source.string;
	NSInteger length = text.length;
	if (!length || !TGEmojiTextCarriesSymbols(text))
		return nil;

	unichar stackUnits[256];
	unichar *units = length <= 256 ? stackUnits : malloc(length * sizeof(unichar));
	if (!units)
		return nil;
	[text getCharacters:units range:NSMakeRange(0, length)];

	NSMutableAttributedString *out = nil;
	NSInteger run = 0;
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

		NSInteger consumed = 0;
		BOOL replaceable = NO;
		NSString *key = TGEmojiMatchAt(units, length, i, size, code, &consumed, &replaceable, glyphs);
		if (!key) {
			i = consumed;
			continue;
		}

		if (!out)
			out = [[NSMutableAttributedString alloc] init];
		if (i > run)
			[out appendAttributedString:[source attributedSubstringFromRange:
												NSMakeRange(run, i - run)]];
		if (replaceable) {
			NSDictionary *base = [source attributesAtIndex:i effectiveRange:NULL];
			CGFloat ascent = 0, descent = 0;
			TGEmojiMetricsOfAttributes(base, &ascent, &descent);
			NSAttributedString *slot = TGEmojiPlaceholderWithMetrics(key, ascent,
				descent, base);
			if (slot)
				[out appendAttributedString:slot];
		}
		i = consumed;
		run = i;
	}

	if (out && length > run)
		[out appendAttributedString:[source attributedSubstringFromRange:
											NSMakeRange(run, length - run)]];

	if (units != stackUnits)
		free(units);
	return out;
}
