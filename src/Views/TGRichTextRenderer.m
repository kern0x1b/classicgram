#import "TGRichTextRenderer.h"
#import "TGRichText.h"
#import "TGEmoji.h"
#import "TGEmojiSubstitution.h"

static const CGFloat kBlockBarWidth = 3.0f;
static const CGFloat kBlockRadius = 4.0f;
static const CGFloat kCodePadX = 3.0f;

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

@implementation TGRichTextRenderer

+ (instancetype)rendererWithLayout:(TGRichTextLayout *)layout {
	TGRichTextRenderer *renderer = [[TGRichTextRenderer alloc] init];
	renderer->_layout = layout;
	return renderer;
}

- (UIColor *)codeBackground {
	return [UIColor colorWithWhite:0.0f alpha:0.06f];
}

- (void)enumerateRunsOf:(TGRichLineBox *)box
			  attribute:(NSString *)attribute
				  shift:(CGFloat)shift
				  block:(void (^)(CGRect rect, NSRange range))handler {
	CTLineRef line = (__bridge CTLineRef)box.line;
	if (!line)
		return;
	CFRange span = CTLineGetStringRange(line);
	if (span.length <= 0)
		return;

	NSInteger limit = box.source.length;
	NSInteger start = (NSUInteger)span.location;
	NSInteger end = MIN(limit, (NSUInteger)(span.location + span.length));
	CGFloat originX = [_layout xOfLine:box shift:shift];

	while (start < end) {
		NSRange run = NSMakeRange(start, 0);
		id value = [box.source attribute:attribute atIndex:start
				   longestEffectiveRange:&run
								 inRange:NSMakeRange(start, end - start)];
		if (run.length == 0)
			run = NSMakeRange(start, 1);
		if (value) {
			CGFloat from = CTLineGetOffsetForStringIndex(line, (CFIndex)run.location,
				NULL);
			CGFloat to = CTLineGetOffsetForStringIndex(line,
				(CFIndex)NSMaxRange(run), NULL);
			if (to < from) {
				CGFloat swap = from;
				from = to;
				to = swap;
			}
			handler(CGRectMake(originX + from, box.top, to - from, box.height), run);
		}
		start = NSMaxRange(run);
	}
}

- (UIColor *)inkOf:(TGRichLineBox *)box at:(NSUInteger)index {
	if (index >= box.source.length)
		return _layout.defaultInk;
	id value = [box.source attribute:(__bridge NSString *)kCTForegroundColorAttributeName
							 atIndex:index
					  effectiveRange:NULL];
	if (!value)
		return _layout.defaultInk;
	CGColorRef colour = (__bridge CGColorRef)value;
	if (CGColorGetAlpha(colour) < 0.05f)
		return _layout.defaultInk;
	return [UIColor colorWithCGColor:colour] ?: _layout.defaultInk;
}

- (void)drawBlockBackgroundsWithShift:(CGFloat)shift {
	CGContextRef context = UIGraphicsGetCurrentContext();
	for (TGRichBlockBox *box in _layout.blocks) {
		CGRect frame = CGRectOffset(box.frame, shift, 0);
		UIColor *tint = box.spec.tint ?: [UIColor grayColor];

		CGContextSetFillColorWithColor(context,
			[tint colorWithAlphaComponent:0.1f].CGColor);
		CGContextAddPath(context,
			[UIBezierPath bezierPathWithRoundedRect:frame
									   cornerRadius:kBlockRadius]
				.CGPath);
		CGContextFillPath(context);

		CGContextSetFillColorWithColor(context, tint.CGColor);
		CGContextAddPath(context,
			[UIBezierPath bezierPathWithRoundedRect:
					CGRectMake(frame.origin.x, frame.origin.y, kBlockBarWidth,
						frame.size.height)
									   cornerRadius:kBlockBarWidth / 2]
				.CGPath);
		CGContextFillPath(context);

		if (box.spec.collapsible)
			[self drawChevronInBlock:frame collapsed:box.collapsed tint:tint];
		else if (!box.spec.code)
			[self drawQuoteMarkInBlock:frame tint:tint];
	}
}

- (void)drawQuoteMarkInBlock:(CGRect)frame tint:(UIColor *)tint {
	CGContextRef context = UIGraphicsGetCurrentContext();
	CGFloat right = CGRectGetMaxX(frame) - 5;
	CGFloat top = frame.origin.y + 5;
	CGContextSetFillColorWithColor(context, tint.CGColor);
	for (NSInteger i = 0; i < 2; i++) {
		CGFloat x = right - 7 + i * 4;
		CGContextFillRect(context, CGRectMake(x, top, 1.5f, 5));
		CGContextFillRect(context, CGRectMake(x, top + 4, 1.5f, 2));
	}
}

- (void)drawChevronInBlock:(CGRect)frame collapsed:(BOOL)collapsed
					  tint:(UIColor *)tint {
	CGContextRef context = UIGraphicsGetCurrentContext();
	CGFloat right = CGRectGetMaxX(frame) - 6;
	CGFloat middle = CGRectGetMaxY(frame) - 8;
	CGContextSaveGState(context);
	CGContextSetStrokeColorWithColor(context, tint.CGColor);
	CGContextSetLineWidth(context, 1.5f);
	CGContextSetLineCap(context, kCGLineCapRound);
	CGContextSetLineJoin(context, kCGLineJoinRound);
	CGFloat rise = collapsed ? 3.0f : -3.0f;
	CGContextMoveToPoint(context, right - 8, middle);
	CGContextAddLineToPoint(context, right - 4, middle + rise);
	CGContextAddLineToPoint(context, right, middle);
	CGContextStrokePath(context);
	CGContextRestoreGState(context);
}

- (void)drawSpoilerCover:(CGRect)rect tint:(UIColor *)tint {
	CGContextRef context = UIGraphicsGetCurrentContext();
	CGContextSaveGState(context);
	CGContextAddPath(context, [UIBezierPath bezierPathWithRoundedRect:CGRectInset(rect, -1, -1) cornerRadius:3].CGPath);
	CGContextClip(context);
	CGContextSetFillColorWithColor(context,
		[tint colorWithAlphaComponent:0.14f].CGColor);
	CGContextFillRect(context, CGRectInset(rect, -1, -1));

	CGContextSetFillColorWithColor(context,
		[tint colorWithAlphaComponent:0.6f].CGColor);
	unsigned int seed = (unsigned int)(rect.origin.x * 7 + rect.origin.y * 13) | 1;
	for (CGFloat y = rect.origin.y + 1; y < CGRectGetMaxY(rect) - 1; y += 3.0f) {
		for (CGFloat x = rect.origin.x; x < CGRectGetMaxX(rect); x += 3.0f) {
			seed = seed * 1103515245u + 12345u;
			CGFloat jitterX = ((seed >> 16) & 3) * 0.5f;
			seed = seed * 1103515245u + 12345u;
			CGFloat jitterY = ((seed >> 16) & 3) * 0.5f;
			CGContextFillRect(context,
				CGRectMake(x + jitterX, y + jitterY, 1.0f, 1.0f));
		}
	}
	CGContextRestoreGState(context);
}

- (void)drawInRect:(CGRect)rect {
	CGContextRef context = UIGraphicsGetCurrentContext();
	if (!context || !_layout.lines.count)
		return;

	CGFloat shift = [_layout shiftForRect:rect];
	CGContextSaveGState(context);
	CGContextTranslateCTM(context, rect.origin.x,
		rect.origin.y + [_layout verticalSlackIn:rect]);

	[self drawBlockBackgroundsWithShift:shift];

	for (TGRichLineBox *box in _layout.lines) {
		[self enumerateRunsOf:box attribute:TGRichCodeAttribute shift:shift
						block:^(CGRect runRect, NSRange range) {
							id plate = [box.source attribute:TGRichCodeAttribute atIndex:range.location effectiveRange:NULL];
							UIColor *fill = [plate isKindOfClass:UIColor.class] ? plate : [self codeBackground];
							CGContextSetFillColorWithColor(context, fill.CGColor);
							CGContextAddPath(context, [UIBezierPath bezierPathWithRoundedRect:CGRectMake(runRect.origin.x - kCodePadX, runRect.origin.y + 1, runRect.size.width + 2 * kCodePadX, runRect.size.height - 2) cornerRadius:3].CGPath);
							CGContextFillPath(context);
						}];
	}

	CGContextSaveGState(context);
	CGContextSetTextMatrix(context, CGAffineTransformIdentity);
	CGContextTranslateCTM(context, 0, _layout.size.height);
	CGContextScaleCTM(context, 1, -1);
	for (TGRichLineBox *box in _layout.lines) {
		CTLineRef line = (__bridge CTLineRef)box.line;
		if (!line)
			continue;
		CGFloat x = [_layout xOfLine:box shift:shift];
		CGFloat baseline = _layout.size.height - (box.top + box.ascent);
		CGContextSetTextPosition(context, x, baseline);
		CTLineDraw(line, context);
		TGEmojiDrawImagesInLine(line, x, baseline);
		TGRichDrawCustomEmojiInLine(line, x, baseline, _layout.customEmojiSource);
	}
	CGContextRestoreGState(context);

	for (TGRichLineBox *box in _layout.lines) {
		[self enumerateRunsOf:box attribute:TGRichStrikeAttribute shift:shift
						block:^(CGRect runRect, NSRange range) {
							CGFloat y = floor(runRect.origin.y + box.ascent * 0.68f) + 0.5f;
							CGContextSetStrokeColorWithColor(context,
								[self inkOf:box at:range.location].CGColor);
							CGContextSetLineWidth(context, 1.0f);
							CGContextMoveToPoint(context, runRect.origin.x, y);
							CGContextAddLineToPoint(context, CGRectGetMaxX(runRect), y);
							CGContextStrokePath(context);
						}];
	}

	for (TGRichLineBox *box in _layout.lines) {
		[self enumerateRunsOf:box attribute:TGRichSpoilerAttribute shift:shift
						block:^(CGRect runRect, NSRange range) {
							if ([_layout rangeIsHidden:range in:box])
								[self drawSpoilerCover:runRect tint:_layout.defaultInk];
						}];
	}

	CGContextRestoreGState(context);
}

- (BOOL)lineBox:(TGRichLineBox **)outBox stringIndex:(NSUInteger *)outIndex
		atPoint:(CGPoint)point inRect:(CGRect)rect {
	CGFloat shift = [_layout shiftForRect:rect];
	CGPoint local = CGPointMake(point.x - rect.origin.x,
		point.y - rect.origin.y - [_layout verticalSlackIn:rect]);

	for (TGRichLineBox *box in _layout.lines) {
		if (local.y < box.top - 2 || local.y > box.top + box.height + 2)
			continue;
		CGFloat x = [_layout xOfLine:box shift:shift];
		if (local.x < x - 4 || local.x > x + box.width + 4)
			continue;
		CTLineRef line = (__bridge CTLineRef)box.line;
		CFIndex index = CTLineGetStringIndexForPosition(line,
			CGPointMake(local.x - x, 0));
		if (index < 0 || (NSUInteger)index >= box.source.length)
			continue;
		if (outBox)
			*outBox = box;
		if (outIndex)
			*outIndex = (NSUInteger)index;
		return YES;
	}
	return NO;
}

- (id)attribute:(NSString *)attribute atPoint:(CGPoint)point inRect:(CGRect)rect {
	TGRichLineBox *box = nil;
	NSUInteger index = 0;
	if (![self lineBox:&box stringIndex:&index atPoint:point inRect:rect])
		return nil;
	return [box.source attribute:attribute atIndex:index effectiveRange:NULL];
}

- (NSDictionary *)linkAtPoint:(CGPoint)point inRect:(CGRect)rect {
	TGRichLineBox *box = nil;
	NSUInteger index = 0;
	if (![self lineBox:&box stringIndex:&index atPoint:point inRect:rect])
		return nil;
	if ([box.source attribute:TGRichSpoilerAttribute atIndex:index effectiveRange:NULL] &&
		[_layout rangeIsHidden:NSMakeRange(index, 1) in:box])
		return nil;
	id value = [box.source attribute:TGRichLinkAttribute atIndex:index
					  effectiveRange:NULL];
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

- (NSUInteger)stringIndexAtPoint:(CGPoint)point inRect:(CGRect)rect {
	if (!_layout.lines.count)
		return 0;

	CGFloat shift = [_layout shiftForRect:rect];
	CGPoint local = CGPointMake(point.x - rect.origin.x,
		point.y - rect.origin.y - [_layout verticalSlackIn:rect]);

	TGRichLineBox *best = _layout.lines.firstObject;
	for (TGRichLineBox *box in _layout.lines) {
		best = box;
		if (local.y <= box.top + box.height)
			break;
	}

	CTLineRef line = (__bridge CTLineRef)best.line;
	if (!line)
		return best.globalOffset;

	CGFloat x = [_layout xOfLine:best shift:shift];
	CFIndex index = CTLineGetStringIndexForPosition(line,
		CGPointMake(local.x - x, 0));
	if (index == kCFNotFound || index < 0)
		index = 0;
	NSInteger localIndex = MIN((NSUInteger)index, best.globalLength);
	return best.globalOffset + localIndex;
}

- (NSArray *)rectsForRange:(NSRange)range inRect:(CGRect)rect {
	NSMutableArray *result = [[NSMutableArray alloc] init];
	if (range.length == 0 || !_layout.lines.count)
		return result;

	CGFloat shift = [_layout shiftForRect:rect];
	CGFloat voffsetY = rect.origin.y + [_layout verticalSlackIn:rect];
	NSInteger rangeEnd = range.location + range.length;

	for (TGRichLineBox *box in _layout.lines) {
		NSInteger boxEnd = box.globalOffset + box.globalLength;
		NSInteger start = MAX(range.location, box.globalOffset);
		NSInteger end = MIN(rangeEnd, boxEnd);
		if (start >= end)
			continue;

		CTLineRef line = (__bridge CTLineRef)box.line;
		if (!line)
			continue;
		CGFloat originX = [_layout xOfLine:box shift:shift];
		CGFloat from = CTLineGetOffsetForStringIndex(line,
			(CFIndex)(start - box.globalOffset), NULL);
		CGFloat to = CTLineGetOffsetForStringIndex(line,
			(CFIndex)(end - box.globalOffset), NULL);
		if (to < from) {
			CGFloat swap = from;
			from = to;
			to = swap;
		}

		CGRect lineRect = CGRectMake(rect.origin.x + originX + from,
			voffsetY + box.top, MAX(2.0f, to - from), box.height);
		[result addObject:[NSValue valueWithCGRect:lineRect]];
	}
	return result;
}

- (BOOL)spoilerAtPoint:(CGPoint)point inRect:(CGRect)rect {
	return [self attribute:TGRichSpoilerAttribute atPoint:point inRect:rect] != nil;
}

- (NSNumber *)collapsibleBlockAtPoint:(CGPoint)point inRect:(CGRect)rect {
	CGFloat shift = [_layout shiftForRect:rect];
	CGPoint local = CGPointMake(point.x - rect.origin.x,
		point.y - rect.origin.y - [_layout verticalSlackIn:rect]);
	for (TGRichBlockBox *box in _layout.blocks) {
		if (!box.spec.collapsible)
			continue;
		if (CGRectContainsPoint(CGRectOffset(box.frame, shift, 0), local))
			return @(box.spec.index);
	}
	return nil;
}

@end
