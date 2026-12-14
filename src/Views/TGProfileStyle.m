#import "TGProfileStyle.h"
#import "TGStringTruncation.h"
#import <CoreText/CoreText.h>
#import "TGDateUtils.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGImageRender.h"

const CGFloat kButtonsRowHeight = 43.0f;
const CGFloat kButtonGutter = 10.0f;
const CGFloat kGroupedInset = 9.0f;
const CGFloat kButtonsRowGutter = 10.0f;
const CGFloat kTitleContainerHeight = 86.0f;
const CGFloat kGroupTitleContainerHeight = 89.0f;
const CGFloat kProfileNameGap = 15.0f;
const CGFloat kGroupNameGap = 13.0f;

CGFloat TGProfileRetinaPixel(void) {
	return [UIScreen mainScreen].scale > 1.5f ? 0.5f : 0.0f;
}

NSString *TGProfileText(id value) {
	if (![value isKindOfClass:[NSString class]])
		return nil;
	NSString *text = [value stringByTrimmingCharactersInSet:
			[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	return text.length ? text : nil;
}

BOOL TGProfileBool(id value) {
	return [value isKindOfClass:[NSNumber class]] && [value boolValue];
}

BOOL TGProfileNotBool(id value) {
	return !TGProfileBool(value);
}

int TGProfileInt(id value) {
	if ([value isKindOfClass:[NSNumber class]])
		return [value intValue];
	return 0;
}

int64_t TGProfileInt64(id value) {
	if ([value isKindOfClass:[NSNumber class]])
		return [value longLongValue];
	if ([value isKindOfClass:[NSString class]])
		return [value longLongValue];
	return 0;
}

id TGProfileObject(id value) {
	return value;
}

NSString *TGProfileInitial(NSString *name) {
	NSString *trimmed = TGProfileText(name);
	if (!trimmed.length)
		return @"?";
	return [TGSafeFirstCharacter(trimmed) uppercaseString];
}

UIImage *TGProfileStretched(NSString *name) {
	UIImage *raw = [UIImage imageNamed:name];
	if (!raw)
		return nil;
	return [raw stretchableImageWithLeftCapWidth:(int)(raw.size.width / 2) topCapHeight:0];
}

BOOL TGProfileCanRenderText(NSString *text) {
	if (!text.length)
		return NO;
	NSInteger length = text.length;
	unichar *chars = (unichar *)malloc(sizeof(unichar) * length);
	if (!chars)
		return NO;
	[text getCharacters:chars range:NSMakeRange(0, length)];
	CGGlyph *glyphs = (CGGlyph *)calloc(length, sizeof(CGGlyph));
	BOOL renderable = NO;
	if (glyphs) {
		NSArray *families = @[ @"AppleColorEmoji", @"Helvetica", @"AppleGothic" ];
		for (NSString *family in families) {
			CTFontRef font = CTFontCreateWithName((__bridge CFStringRef)family, 16, NULL);
			if (!font)
				continue;
			BOOL all = CTFontGetGlyphsForCharacters(font, chars, glyphs, (CFIndex)length);
			CFRelease(font);
			if (all) {
				renderable = YES;
				break;
			}
		}
		free(glyphs);
	}
	free(chars);
	return renderable;
}

NSString *TGProfileLastSeenText(long long wasOnline) {
	if (wasOnline <= 0)
		return nil;
	NSString *stamp = [TGDateUtils stringForLastSeen:(int)wasOnline];
	if (!stamp.length)
		return nil;
	return TGStr_LastSeen_AtDate(stamp);
}
