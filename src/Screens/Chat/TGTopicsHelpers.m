#import "TGTopicsHelpers.h"

#import "TGCacheTrim.h"
#import "TGDateUtils.h"
#import "TGStringTruncation.h"

const CGFloat kTopicRowHeight = 73.0f;
const CGFloat kTopicAvatar = 56.0f;
const CGFloat kTopicAvatarLeft = 8.0f;
const CGFloat kTopicTextLeft = 73.0f;
NSMutableDictionary *TGTopicAvatarCache = nil;
static NSMutableArray *TGTopicAvatarOrder = nil;

UIImage *TGTopicBadgeImage(void) {
	static UIImage *normal = nil;
	if (!normal) {
		UIImage *raw = [UIImage imageNamed:@"DialogListUnreadBadge.png"];
		normal = [raw stretchableImageWithLeftCapWidth:(int)(raw.size.width / 2)
										  topCapHeight:(int)(raw.size.height / 2)];
	}
	return normal;
}

UIImage *TGTopicBadgeHighlightedImage(void) {
	static UIImage *highlighted = nil;
	if (!highlighted) {
		UIImage *raw = [UIImage imageNamed:@"DialogListUnreadBadge_Highlighted.png"];
		highlighted = [raw stretchableImageWithLeftCapWidth:(int)(raw.size.width / 2)
											   topCapHeight:(int)(raw.size.height / 2)];
	}
	return highlighted;
}

NSString *TGTopicDate(NSTimeInterval unix) {
	if (unix <= 0)
		return @"";
	return [TGDateUtils stringForMessageListDate:(int)unix] ?: @"";
}

BOOL TGTopicFlag(NSDictionary *topic, NSString *key) {
	id value = [topic isKindOfClass:[NSDictionary class]] ? topic[key] : nil;
	return [value isKindOfClass:[NSNumber class]] && [value boolValue];
}

NSInteger TGTopicInteger(NSDictionary *topic, NSString *key) {
	id value = [topic isKindOfClass:[NSDictionary class]] ? topic[key] : nil;
	return [value isKindOfClass:[NSNumber class]] ? [value integerValue] : 0;
}

long long TGTopicLongLong(NSDictionary *topic, NSString *key) {
	id value = [topic isKindOfClass:[NSDictionary class]] ? topic[key] : nil;
	return [value isKindOfClass:[NSNumber class]] ? [value longLongValue] : 0;
}

double TGTopicDouble(NSDictionary *topic, NSString *key) {
	id value = [topic isKindOfClass:[NSDictionary class]] ? topic[key] : nil;
	return [value isKindOfClass:[NSNumber class]] ? [value doubleValue] : 0;
}

NSString *TGTopicString(NSDictionary *topic, NSString *key) {
	id value = [topic isKindOfClass:[NSDictionary class]] ? topic[key] : nil;
	return [value isKindOfClass:[NSString class]] ? value : @"";
}

NSString *TGTopicInitial(NSString *name) {
	if (!name.length)
		return @"?";
	return [TGSafeFirstCharacter(name) uppercaseString];
}

UIImage *TGTopicPlateImage(void) {
	static UIImage *plate = nil;
	if (!plate)
		plate = [[UIImage imageNamed:@"DialogListCell.png"] stretchableImageWithLeftCapWidth:1 topCapHeight:0];
	return plate;
}

CGFloat TGTopicAvatarCornerRadius(CGFloat side) {
	if (fabs(side - 70) < 0.5f)
		return 9;
	if (fabs(side - 56) < 0.5f)
		return 5;
	if (fabs(side - 40) < 0.5f)
		return 4;
	if (fabs(side - 30) < 0.5f)
		return 3;
	return round(side * 0.09f);
}

UIImage *TGTopicDrawAvatar(NSString *initials, CGFloat size, NSInteger rgb) {
	UIGraphicsBeginImageContextWithOptions(CGSizeMake(size, size), NO, 0);
	CGContextRef ctx = UIGraphicsGetCurrentContext();

	CGRect shapeRect = CGRectMake(0, 0, size, size);
	CGFloat shapeRadius = TGTopicAvatarCornerRadius(size);
	UIBezierPath *shape = [UIBezierPath bezierPathWithRoundedRect:shapeRect cornerRadius:shapeRadius];
	CGContextSetRGBFillColor(ctx,
		((rgb >> 16) & 0xff) / 255.0f,
		((rgb >> 8) & 0xff) / 255.0f,
		(rgb & 0xff) / 255.0f, 1.0f);
	CGContextAddPath(ctx, shape.CGPath);
	CGContextFillPath(ctx);

	CGContextSaveGState(ctx);
	CGContextAddPath(ctx, shape.CGPath);
	CGContextClip(ctx);

	NSString *text = initials.length ? initials : @"?";
	UIFont *font = [UIFont boldSystemFontOfSize:size * 0.4f];
	CGSize textSize = [text sizeWithFont:font];
	[[UIColor whiteColor] set];
	[text drawAtPoint:CGPointMake((size - textSize.width) / 2,
						  (size - textSize.height) / 2)
			 withFont:font];
	CGContextRestoreGState(ctx);

	UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
	UIGraphicsEndImageContext();
	return image;
}

void TGTopicFlushAvatarCache(void) {
	[TGTopicAvatarCache removeAllObjects];
	[TGTopicAvatarOrder removeAllObjects];
}

UIImage *TGTopicAvatarImage(NSString *initials, CGFloat size, NSInteger rgb) {
	if (!TGTopicAvatarCache)
		TGTopicAvatarCache = [[NSMutableDictionary alloc] init];
	if (!TGTopicAvatarOrder)
		TGTopicAvatarOrder = [[NSMutableArray alloc] init];

	NSString *letter = initials.length ? initials : @"?";
	NSString *key = [NSString stringWithFormat:@"%ld.%@.%d", (long)rgb, letter, (int)size];
	UIImage *cached = [TGTopicAvatarCache objectForKey:key];
	if (cached)
		return cached;

	UIImage *image = TGTopicDrawAvatar(initials, size, rgb);
	if (image) {
		if (!TGTopicAvatarCache[key])
			[TGTopicAvatarOrder addObject:key];
		NSArray *stale = TGCacheTrimKeys(TGTopicAvatarOrder, 48, 36);
		if (stale.count) {
			[TGTopicAvatarCache removeObjectsForKeys:stale];
			[TGTopicAvatarOrder removeObjectsInArray:stale];
		}
		[TGTopicAvatarCache setObject:image forKey:key];
	}
	return image;
}

const NSInteger kTopicNameAlertEdit = 92;
const NSInteger kTopicDeleteAlert = 93;
const NSInteger kTopicUnpinAllAlert = 94;
