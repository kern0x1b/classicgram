#import "TGRichTextLayout.h"
#import "TGRichText.h"
#import "TGEmojiSubstitution.h"
#import "TDLib.h"

static const CGFloat kBlockLeftInset = 10.0f;
static const CGFloat kBlockRightInset = 8.0f;
static const CGFloat kBlockPadTop = 4.0f;
static const CGFloat kBlockPadBottom = 4.0f;
static const CGFloat kBlockGap = 4.0f;
static const NSInteger kCollapsedBlockLines = 3;

@implementation TGRichBlockSpec
@end

@implementation TGRichLineBox
@end

@implementation TGRichBlockBox
@end

CTFontRef TGRichCreateFont(UIFont *font, CTFontSymbolicTraits traits) {
	CTFontRef base = CTFontCreateWithName((__bridge CFStringRef)font.fontName,
		font.pointSize, NULL);
	if (!base)
		return NULL;
	if (traits == 0)
		return base;

	CTFontRef shaped = CTFontCreateCopyWithSymbolicTraits(base, font.pointSize, NULL,
		traits, traits);
	if (shaped) {
		CFRelease(base);
		return shaped;
	}

	UIFont *fallback = nil;
	if (traits & kCTFontBoldTrait)
		fallback = [UIFont boldSystemFontOfSize:font.pointSize];
	else if (traits & kCTFontItalicTrait)
		fallback = [UIFont italicSystemFontOfSize:font.pointSize];
	if (!fallback)
		return base;

	CFRelease(base);
	return CTFontCreateWithName((__bridge CFStringRef)fallback.fontName,
		fallback.pointSize, NULL);
}

#pragma mark - layout

@interface TGRichTextLayout ()
@property (nonatomic, readonly) BOOL carriesCollapsedBlocks;
@end

@implementation TGRichTextLayout {
	NSAttributedString *_text;
	NSMutableArray *_lines;
	NSMutableArray *_blocks;
	CGSize _size;
	NSTextAlignment _alignment;
	BOOL _carriesSpoilers;
	BOOL _carriesCollapsedBlocks;
	UIColor *_defaultInk;
	id<TGRichTextCustomEmojiSource> _emojiSource;
}

@synthesize size = _size;
@synthesize carriesSpoilers = _carriesSpoilers;
@synthesize carriesCollapsedBlocks = _carriesCollapsedBlocks;
@synthesize customEmojiSource = _emojiSource;

static NSAttributedString *TGRichSubstituteEmoji(NSAttributedString *source, TGEmojiGlyphs *glyphs) {
	if (!source.length)
		return source;

	NSMutableAttributedString *out = nil;
	NSInteger index = 0;
	NSInteger length = source.length;
	while (index < length) {
		NSRange run = NSMakeRange(index, 0);
		id spoiler = [source attribute:TGRichSpoilerAttribute atIndex:index
				 longestEffectiveRange:&run
							   inRange:NSMakeRange(index, length - index)];
		if (run.length == 0)
			run = NSMakeRange(index, 1);
		NSAttributedString *piece = [source attributedSubstringFromRange:run];
		NSAttributedString *swapped = spoiler ? nil : TGEmojiSubstituteInString(piece, glyphs);
		if (swapped && !out) {
			out = [[NSMutableAttributedString alloc] init];
			if (run.location > 0) {
				NSAttributedString *prefix = [source attributedSubstringFromRange:NSMakeRange(0, run.location)];
				[out appendAttributedString:prefix];
			}
		}
		if (out)
			[out appendAttributedString:swapped ?: piece];
		index = NSMaxRange(run);
	}
	return out ?: source;
}

static void TGRichDrawCustomEmojiInLine(CTLineRef line, CGFloat left, CGFloat baseline,
	id<TGRichTextCustomEmojiSource> emojiSource) {
	CGContextRef context = UIGraphicsGetCurrentContext();
	if (!context || !line)
		return;

	CFArrayRef runs = CTLineGetGlyphRuns(line);
	CFIndex runCount = runs ? CFArrayGetCount(runs) : 0;
	for (CFIndex slot = 0; slot < runCount; slot++) {
		CTRunRef glyphRun = (CTRunRef)CFArrayGetValueAtIndex(runs, slot);
		NSDictionary *attributes = (__bridge NSDictionary *)CTRunGetAttributes(glyphRun);
		NSNumber *idValue = attributes[TGRichCustomEmojiAttribute];
		if (!idValue)
			continue;

		long long customEmojiId = [idValue longLongValue];
		UIImage *image = [emojiSource imageForCustomEmojiId:customEmojiId];
		if (!image) {
			[emojiSource requestImageForCustomEmojiId:customEmojiId];
			continue;
		}

		CFIndex glyphCount = CTRunGetGlyphCount(glyphRun);
		if (glyphCount < 1)
			continue;

		CGPoint position = CGPointZero;
		CTRunGetPositions(glyphRun, CFRangeMake(0, 1), &position);
		CGFloat ascent = 0, descent = 0;
		CGFloat advance = (CGFloat)CTRunGetTypographicBounds(glyphRun,
			CFRangeMake(0, 1), &ascent, &descent, NULL);
		CGRect box = CGRectMake(left + position.x, baseline - descent, advance,
			ascent + descent);
		CGContextDrawImage(context, box, image.CGImage);
	}
}

static CGFloat TGRichLineAdvance(CTLineRef line, UIFont *base, CGFloat *ascentOut) {
	CGFloat ascent = 0, descent = 0, leading = 0;
	CTLineGetTypographicBounds(line, &ascent, &descent, &leading);
	if (ascent < base.ascender)
		ascent = base.ascender;
	if (descent < -base.descender)
		descent = -base.descender;
	if (ascentOut)
		*ascentOut = ascent;
	CGFloat advance = ceil(ascent + descent);
	return MAX(advance, base.lineHeight);
}

- (UIFont *)baseFontOf:(NSAttributedString *)text {
	if (!text.length)
		return [UIFont systemFontOfSize:16];
	id value = [text attribute:(__bridge NSString *)kCTFontAttributeName atIndex:0
				effectiveRange:NULL];
	if (!value)
		return [UIFont systemFontOfSize:16];
	CTFontRef font = (__bridge CTFontRef)value;
	NSString *name = CFBridgingRelease(CTFontCopyPostScriptName(font));
	UIFont *shaped = [UIFont fontWithName:name size:CTFontGetSize(font)];
	return shaped ?: [UIFont systemFontOfSize:CTFontGetSize(font)];
}

- (void)appendParagraph:(NSAttributedString *)paragraph
					atX:(CGFloat)left
			  available:(CGFloat)available
			   baseFont:(UIFont *)base
			 blockLimit:(NSInteger)blockLimit
			   maxLines:(NSInteger)maxLines
				 cursor:(CGFloat *)cursor
			 lineBudget:(NSInteger *)lineBudget
			  laidLines:(NSInteger *)laidLines
			 globalBase:(NSUInteger)globalBase {
	if (available < 8)
		available = 8;

	CFIndex length = (CFIndex)paragraph.length;
	if (length == 0) {
		CTLineRef empty = CTLineCreateWithAttributedString(
			(__bridge CFAttributedStringRef)paragraph);
		if (!empty)
			return;
		TGRichLineBox *box = [[TGRichLineBox alloc] init];
		box.line = CFBridgingRelease(empty);
		box.source = paragraph;
		box.left = left;
		box.available = available;
		box.top = *cursor;
		box.ascent = base.ascender;
		box.height = base.lineHeight;
		box.width = 0;
		box.rightAligned = (_alignment == NSTextAlignmentRight);
		box.globalOffset = globalBase;
		box.globalLength = 0;
		[_lines addObject:box];
		*cursor += box.height;
		(*laidLines)++;
		if (*lineBudget > 0)
			(*lineBudget)--;
		return;
	}

	CTTypesetterRef setter = CTTypesetterCreateWithAttributedString(
		(__bridge CFAttributedStringRef)paragraph);
	if (!setter)
		return;

	NSMutableDictionary *tokenAttributes =
		[[paragraph attributesAtIndex:0 effectiveRange:NULL] mutableCopy];
	[tokenAttributes removeObjectForKey:
			(__bridge NSString *)kCTRunDelegateAttributeName];
	[tokenAttributes removeObjectForKey:@"TGEmojiKey"];
	[tokenAttributes removeObjectForKey:TGRichSpoilerAttribute];
	[tokenAttributes removeObjectForKey:TGRichCodeAttribute];
	[tokenAttributes setObject:(__bridge id)_defaultInk.CGColor
						forKey:(__bridge NSString *)kCTForegroundColorAttributeName];
	NSAttributedString *ellipsis = [[NSAttributedString alloc]
		initWithString:@"…"
			attributes:tokenAttributes];

	CFIndex start = 0;
	while (start < length) {
		BOOL lastAllowed = NO;
		if (maxLines > 0 && *lineBudget <= 1)
			lastAllowed = YES;
		if (blockLimit > 0 && *laidLines >= blockLimit - 1)
			lastAllowed = YES;

		CFIndex lineStart = start;
		CFIndex consumedCount = 0;
		CTLineRef line = NULL;
		if (lastAllowed) {
			CTLineRef whole = CTTypesetterCreateLine(setter,
				CFRangeMake(start, length - start));
			CFIndex fits = CTTypesetterSuggestLineBreak(setter, start, available);
			if (whole && fits < length - start) {
				CTLineRef token = CTLineCreateWithAttributedString(
					(__bridge CFAttributedStringRef)ellipsis);
				if (token) {
					line = CTLineCreateTruncatedLine(whole, available,
						kCTLineTruncationEnd, token);
					CFRelease(token);
				}
			}
			if (!line && whole)
				line = (CTLineRef)CFRetain(whole);
			if (whole)
				CFRelease(whole);
			consumedCount = length - lineStart;
			start = length;
		} else {
			CFIndex count = CTTypesetterSuggestLineBreak(setter, start, available);
			if (count < 1)
				break;
			line = CTTypesetterCreateLine(setter, CFRangeMake(start, count));
			consumedCount = count;
			start += count;
		}
		if (!line)
			break;

		CGFloat ascent = 0;
		CGFloat advance = TGRichLineAdvance(line, base, &ascent);
		TGRichLineBox *box = [[TGRichLineBox alloc] init];
		box.line = CFBridgingRelease(line);
		box.source = paragraph;
		box.left = left;
		box.available = available;
		box.top = *cursor;
		box.ascent = ascent;
		box.height = advance;
		box.width = (CGFloat)CTLineGetTypographicBounds(
			(__bridge CTLineRef)box.line, NULL, NULL, NULL);
		box.rightAligned = (_alignment == NSTextAlignmentRight);
		box.globalOffset = globalBase + (NSUInteger)lineStart;
		box.globalLength = (NSUInteger)consumedCount;
		[_lines addObject:box];
		*cursor += advance;
		(*laidLines)++;
		if (*lineBudget > 0)
			(*lineBudget)--;

		if (maxLines > 0 && *lineBudget <= 0)
			break;
		if (blockLimit > 0 && *laidLines >= blockLimit)
			break;
	}
	CFRelease(setter);
}

- (void)appendSegment:(NSAttributedString *)segment
				  atX:(CGFloat)left
			available:(CGFloat)available
			 baseFont:(UIFont *)base
		   blockLimit:(NSInteger)blockLimit
			 maxLines:(NSInteger)maxLines
			   cursor:(CGFloat *)cursor
		   lineBudget:(NSInteger *)lineBudget
		   globalBase:(NSUInteger)globalBase {
	NSString *plain = segment.string;
	NSInteger length = plain.length;
	NSInteger start = 0;
	NSInteger laid = 0;

	while (start <= length) {
		NSRange search = NSMakeRange(start, length - start);
		NSRange newline = [plain rangeOfString:@"\n" options:0 range:search];
		NSInteger end = (newline.location == NSNotFound) ? length : newline.location;
		NSAttributedString *paragraph = [segment attributedSubstringFromRange:
				NSMakeRange(start, end - start)];
		[self appendParagraph:paragraph atX:left available:available baseFont:base
				   blockLimit:blockLimit
					 maxLines:maxLines
					   cursor:cursor
				   lineBudget:lineBudget
					laidLines:&laid
				   globalBase:globalBase + start];

		if (maxLines > 0 && *lineBudget <= 0)
			return;
		if (blockLimit > 0 && laid >= blockLimit)
			return;
		if (newline.location == NSNotFound)
			return;
		start = newline.location + 1;
	}
}

+ (TGRichTextLayout *)layoutWithText:(NSAttributedString *)text
							   width:(CGFloat)width
							maxLines:(NSInteger)maxLines
						   alignment:(NSTextAlignment)alignment
					  expandedBlocks:(NSSet *)expandedBlocks
						  emojiSource:(id<TGRichTextCustomEmojiSource>)emojiSource
							  glyphs:(TGEmojiGlyphs *)glyphs {
	if (!text.length || width < 1)
		return nil;
	TGRichTextLayout *layout = [[TGRichTextLayout alloc] init];
	layout->_emojiSource = emojiSource;
	[layout buildWithText:text width:width maxLines:maxLines alignment:alignment
		   expandedBlocks:expandedBlocks glyphs:glyphs];
	return layout;
}

- (void)buildWithText:(NSAttributedString *)text
				width:(CGFloat)width
			 maxLines:(NSInteger)maxLines
			alignment:(NSTextAlignment)alignment
	   expandedBlocks:(NSSet *)expandedBlocks
			   glyphs:(TGEmojiGlyphs *)glyphs {
	_alignment = alignment;
	_lines = [NSMutableArray array];
	_blocks = [NSMutableArray array];
	_text = TGRichSubstituteEmoji(text, glyphs);
	_defaultInk = [self opaqueInkOf:_text];
	_carriesSpoilers = [self stringCarries:TGRichSpoilerAttribute in:_text];

	UIFont *base = [self baseFontOf:_text];
	CGFloat cursor = 0;
	CGFloat rightMost = 0;
	NSInteger budget = maxLines;
	NSInteger index = 0;
	NSInteger length = _text.length;

	while (index < length) {
		if (maxLines > 0 && budget <= 0)
			break;

		NSRange run = NSMakeRange(index, 0);
		TGRichBlockSpec *spec = [_text attribute:TGRichBlockAttribute atIndex:index
						   longestEffectiveRange:&run
										 inRange:NSMakeRange(index, length - index)];
		if (run.length == 0)
			run = NSMakeRange(index, 1);

		NSRange trimmed = run;
		BOOL blockFollows = NSMaxRange(run) < length &&
			[_text attribute:TGRichBlockAttribute atIndex:NSMaxRange(run)
				effectiveRange:NULL] != nil;
		while (trimmed.length > 0 && (spec || blockFollows || _blocks.count) &&
			[_text.string characterAtIndex:NSMaxRange(trimmed) - 1] == '\n')
			trimmed.length--;
		while (trimmed.length > 0 && (spec || _blocks.count) &&
			[_text.string characterAtIndex:trimmed.location] == '\n') {
			trimmed.location++;
			trimmed.length--;
		}
		NSAttributedString *segment = [_text attributedSubstringFromRange:trimmed];
		if (!segment.length && (spec || blockFollows || _blocks.count)) {
			index = NSMaxRange(run);
			continue;
		}

		if (!spec) {
			NSInteger before = _lines.count;
			[self appendSegment:segment atX:0 available:width baseFont:base
					 blockLimit:0
					   maxLines:maxLines
						 cursor:&cursor
					 lineBudget:&budget
					 globalBase:trimmed.location];
			for (NSInteger i = before; i < _lines.count; i++) {
				TGRichLineBox *box = [_lines objectAtIndex:i];
				rightMost = MAX(rightMost, box.left + ceil(box.width));
			}
			index = NSMaxRange(run);
			continue;
		}

		BOOL collapsed = spec.collapsible &&
			![expandedBlocks containsObject:@(spec.index)];
		if (collapsed)
			_carriesCollapsedBlocks = YES;

		CGFloat blockTop = cursor + (_lines.count ? kBlockGap : 0);
		cursor = blockTop + kBlockPadTop;
		CGFloat inner = width - kBlockLeftInset - kBlockRightInset;
		NSInteger before = _lines.count;

		if (spec.code && spec.language.length) {
			CTFontRef titleFont = TGRichCreateFont(
				[UIFont boldSystemFontOfSize:floor(base.pointSize * 0.8f)], 0);
			NSMutableDictionary *titleAttributes = [NSMutableDictionary dictionary];
			if (titleFont) {
				[titleAttributes setObject:CFBridgingRelease(titleFont)
									forKey:(__bridge NSString *)kCTFontAttributeName];
			}
			[titleAttributes setObject:(__bridge id)spec.tint.CGColor
								forKey:(__bridge NSString *)kCTForegroundColorAttributeName];
			NSAttributedString *title = [[NSAttributedString alloc]
				initWithString:[spec.language capitalizedString]
					attributes:titleAttributes];
			NSInteger spare = 0;
			NSInteger titleBudget = 1;
			[self appendParagraph:title atX:kBlockLeftInset available:inner
						 baseFont:base
					   blockLimit:0
						 maxLines:1
						   cursor:&cursor
					   lineBudget:&titleBudget
						laidLines:&spare
					   globalBase:trimmed.location];
		}

		[self appendSegment:segment atX:kBlockLeftInset available:inner baseFont:base
				 blockLimit:(collapsed ? kCollapsedBlockLines : 0)maxLines:maxLines
					 cursor:&cursor
				 lineBudget:&budget
				 globalBase:trimmed.location];

		CGFloat blockRight = kBlockLeftInset + 24;
		for (NSInteger i = before; i < _lines.count; i++) {
			TGRichLineBox *box = [_lines objectAtIndex:i];
			blockRight = MAX(blockRight, box.left + ceil(box.width));
		}
		blockRight = MIN(blockRight + kBlockRightInset, width);
		for (NSInteger i = before; i < _lines.count; i++)
			((TGRichLineBox *)[_lines objectAtIndex:i]).rightLimit =
				blockRight - kBlockRightInset;
		cursor += kBlockPadBottom;

		TGRichBlockBox *blockBox = [[TGRichBlockBox alloc] init];
		blockBox.spec = spec;
		blockBox.collapsed = collapsed;
		blockBox.frame = CGRectMake(0, blockTop, blockRight, cursor - blockTop);
		[_blocks addObject:blockBox];
		rightMost = MAX(rightMost, blockRight);

		cursor += kBlockGap;
		index = NSMaxRange(run);
	}

	if (_blocks.count && _lines.count) {
		TGRichBlockBox *last = [_blocks lastObject];
		if (fabs(CGRectGetMaxY(last.frame) + kBlockGap - cursor) < 0.01f)
			cursor -= kBlockGap;
	}

	_size = CGSizeMake(ceil(MIN(rightMost, width)), ceil(cursor));

	for (TGRichLineBox *box in _lines)
		if (box.rightLimit < 0.5f)
			box.rightLimit = _size.width;
}

- (BOOL)stringCarries:(NSString *)attribute in:(NSAttributedString *)text {
	NSInteger index = 0;
	while (index < text.length) {
		NSRange run = NSMakeRange(index, 0);
		id value = [text attribute:attribute atIndex:index
			 longestEffectiveRange:&run
						   inRange:NSMakeRange(index, text.length - index)];
		if (value)
			return YES;
		index = run.length ? NSMaxRange(run) : index + 1;
	}
	return NO;
}

- (UIColor *)opaqueInkOf:(NSAttributedString *)text {
	NSInteger index = 0;
	while (index < text.length) {
		NSRange run = NSMakeRange(index, 0);
		id value = [text attribute:(__bridge NSString *)kCTForegroundColorAttributeName
						   atIndex:index
			 longestEffectiveRange:&run
						   inRange:NSMakeRange(index, text.length - index)];
		if (value && CGColorGetAlpha((__bridge CGColorRef)value) > 0.05f)
			return [UIColor colorWithCGColor:(__bridge CGColorRef)value];
		index = run.length ? NSMaxRange(run) : index + 1;
	}
	return [UIColor darkGrayColor];
}

- (CGFloat)shiftForRect:(CGRect)rect {
	if (_alignment != NSTextAlignmentRight)
		return 0;
	return MAX(0.0f, rect.size.width - _size.width);
}

- (CGFloat)verticalSlackIn:(CGRect)rect {
	return floor(MAX(0.0f, rect.size.height - _size.height) / 2);
}

- (CGFloat)xOfLine:(TGRichLineBox *)box shift:(CGFloat)shift {
	if (box.rightAligned) {
		CGFloat limit = box.rightLimit > 0.5f ? box.rightLimit
											  : box.left + box.available;
		return shift + MAX(box.left, limit - box.width);
	}
	return shift + box.left;
}

- (BOOL)rangeIsHidden:(NSRange)range in:(TGRichLineBox *)box {
	if (range.location >= box.source.length)
		return NO;
	id value = [box.source attribute:(__bridge NSString *)kCTForegroundColorAttributeName
							 atIndex:range.location
					  effectiveRange:NULL];
	if (!value)
		return NO;
	return CGColorGetAlpha((__bridge CGColorRef)value) < 0.05f;
}

@end
