#import "TGVideoCaptureArt.h"
#import "TGImageRender.h"
#import "TGTheme.h"

static const CGFloat kVideoCaptureShutterSide = 68.0f;
static const CGFloat kNoteMuteSide = 24.0f;
static const CGFloat kNoteLockWidth = 30.0f;
static const CGFloat kNoteLockHeight = 44.0f;
static const CGFloat kNoteControlSide = 44.0f;

@implementation TGVideoCaptureArt

+ (CGFloat)shutterSide {
	return kVideoCaptureShutterSide;
}

+ (CGFloat)muteSide {
	return kNoteMuteSide;
}

+ (CGFloat)lockWidth {
	return kNoteLockWidth;
}

+ (CGFloat)lockHeight {
	return kNoteLockHeight;
}

+ (CGFloat)controlSide {
	return kNoteControlSide;
}

+ (UIColor *)recordColour {
	return [UIColor colorWithRed:0xf3 / 255.0f green:0x3d / 255.0f
							blue:0x2b / 255.0f
						   alpha:1.0f];
}

+ (UIColor *)hintColour {
	return [UIColor colorWithRed:0x95 / 255.0f green:0x97 / 255.0f
							blue:0xa0 / 255.0f
						   alpha:1.0f];
}

+ (UIImage *)shutterRecording:(BOOL)recording pressed:(BOOL)pressed {
	CGFloat side = kVideoCaptureShutterSide;
	UIImage *image = TGRenderImage(CGSizeMake(side, side), NO, 0.0f, ^{
		CGContextRef context = UIGraphicsGetCurrentContext();

		CGContextSetShadowWithColor(context, CGSizeMake(0, 1), 2.0f,
			[UIColor colorWithWhite:0 alpha:0.4f].CGColor);
		CGContextSetStrokeColorWithColor(context,
			[UIColor colorWithWhite:1 alpha:pressed ? 0.7f : 1.0f].CGColor);
		CGContextSetLineWidth(context, 4.0f);
		CGContextStrokeEllipseInRect(context, CGRectMake(4, 4, side - 8, side - 8));
		CGContextSetShadowWithColor(context, CGSizeZero, 0, NULL);

		CGContextSetFillColorWithColor(context,
			[UIColor colorWithRed:0.85f green:0.16f blue:0.14f
							alpha:pressed ? 0.7f : 1.0f]
				.CGColor);
		if (recording) {
			CGFloat inner = 26.0f;
			CGRect square = CGRectMake((side - inner) / 2, (side - inner) / 2, inner, inner);
			CGContextAddPath(context,
				[UIBezierPath bezierPathWithRoundedRect:square cornerRadius:4].CGPath);
			CGContextFillPath(context);
		} else {
			CGFloat inner = side - 20;
			CGContextFillEllipseInRect(context,
				CGRectMake((side - inner) / 2, (side - inner) / 2, inner, inner));
		}
	});
	return image;
}

+ (UIImage *)muteBadge {
	static UIImage *badge = nil;
	if (badge != nil)
		return badge;

	CGFloat side = kNoteMuteSide;
	badge = TGRenderImage(CGSizeMake(side, side), NO, 0.0f, ^{
		CGContextRef context = UIGraphicsGetCurrentContext();
		CGContextSetFillColorWithColor(context,
			[UIColor colorWithWhite:0 alpha:0.4f].CGColor);
		CGContextFillEllipseInRect(context, CGRectMake(0, 0, side, side));

		[[UIColor whiteColor] setFill];
		UIBezierPath *speaker = [UIBezierPath bezierPath];
		[speaker moveToPoint:CGPointMake(6.5f, 10.0f)];
		[speaker addLineToPoint:CGPointMake(9.5f, 10.0f)];
		[speaker addLineToPoint:CGPointMake(13.0f, 6.0f)];
		[speaker addLineToPoint:CGPointMake(13.0f, 18.0f)];
		[speaker addLineToPoint:CGPointMake(9.5f, 14.0f)];
		[speaker addLineToPoint:CGPointMake(6.5f, 14.0f)];
		[speaker closePath];
		[speaker fill];

		UIBezierPath *slash = [UIBezierPath bezierPath];
		slash.lineWidth = 1.5f;
		slash.lineCapStyle = kCGLineCapRound;
		[slash moveToPoint:CGPointMake(15.5f, 9.0f)];
		[slash addLineToPoint:CGPointMake(19.5f, 15.0f)];
		[slash moveToPoint:CGPointMake(19.5f, 9.0f)];
		[slash addLineToPoint:CGPointMake(15.5f, 15.0f)];
		[[UIColor whiteColor] setStroke];
		[slash stroke];
	});
	return badge;
}

+ (UIImage *)lockPlateEngaged:(BOOL)engaged {
	CGFloat width = kNoteLockWidth;
	CGFloat height = kNoteLockHeight;
	UIImage *image = TGRenderImage(CGSizeMake(width, height), NO, 0.0f, ^{
		CGContextRef context = UIGraphicsGetCurrentContext();
		UIColor *accent = [[TGTheme shared] accentColour];

		CGRect plate = CGRectInset(CGRectMake(0, 0, width, height), 1.0f, 1.0f);
		CGFloat plateRadius = plate.size.width / 2;
		UIBezierPath *shell = [UIBezierPath bezierPathWithRoundedRect:plate cornerRadius:plateRadius];
		CGContextSetShadowWithColor(context, CGSizeMake(0, 1), 2.0f,
			[UIColor colorWithWhite:0 alpha:0.25f].CGColor);
		[(engaged ? accent : [UIColor whiteColor]) setFill];
		[shell fill];
		CGContextSetShadowWithColor(context, CGSizeZero, 0, NULL);
		shell.lineWidth = 1.0f;
		[[UIColor colorWithWhite:0 alpha:0.15f] setStroke];
		[shell stroke];

		UIColor *ink = engaged ? [UIColor whiteColor] : accent;
		[ink setFill];
		[ink setStroke];

		CGFloat centre = width / 2;
		CGFloat bodyTop = 17.0f;
		CGPoint shackleCentre = CGPointMake(centre, bodyTop);
		UIBezierPath *shackle = [UIBezierPath
			bezierPathWithArcCenter:shackleCentre
							 radius:4.0f
						 startAngle:M_PI
						   endAngle:0
						  clockwise:YES];
		shackle.lineWidth = 1.5f;
		[shackle stroke];
		if (!engaged) {
			UIBezierPath *stem = [UIBezierPath bezierPath];
			stem.lineWidth = 1.5f;
			[stem moveToPoint:CGPointMake(centre + 4.0f, bodyTop)];
			[stem addLineToPoint:CGPointMake(centre + 4.0f, bodyTop + 2.5f)];
			[stem stroke];
		}
		[[UIBezierPath bezierPathWithRoundedRect:
				CGRectMake(centre - 6.0f, bodyTop, 12.0f, 10.0f)
									cornerRadius:2.0f] fill];

		if (!engaged) {
			UIBezierPath *chevron = [UIBezierPath bezierPath];
			chevron.lineWidth = 1.5f;
			chevron.lineCapStyle = kCGLineCapRound;
			chevron.lineJoinStyle = kCGLineJoinRound;
			[chevron moveToPoint:CGPointMake(centre - 4.0f, height - 8.0f)];
			[chevron addLineToPoint:CGPointMake(centre, height - 12.0f)];
			[chevron addLineToPoint:CGPointMake(centre + 4.0f, height - 8.0f)];
			[chevron stroke];
		}
	});
	return image;
}

+ (UIImage *)stopPressed:(BOOL)pressed {
	CGFloat side = kNoteControlSide;
	UIImage *image = TGRenderImage(CGSizeMake(side, side), NO, 0.0f, ^{
		CGContextRef context = UIGraphicsGetCurrentContext();

		CGRect disc = CGRectInset(CGRectMake(0, 0, side, side), 5.0f, 5.0f);
		CGContextSetShadowWithColor(context, CGSizeMake(0, 1), 1.5f,
			[UIColor colorWithWhite:0 alpha:0.25f].CGColor);
		CGContextSetFillColorWithColor(context,
			[[self recordColour] colorWithAlphaComponent:pressed ? 0.7f : 1.0f].CGColor);
		CGContextFillEllipseInRect(context, disc);
		CGContextSetShadowWithColor(context, CGSizeZero, 0, NULL);

		CGFloat inner = 13.0f;
		CGRect square = CGRectMake((side - inner) / 2, (side - inner) / 2, inner, inner);
		[[UIColor whiteColor] setFill];
		[[UIBezierPath bezierPathWithRoundedRect:square cornerRadius:2.0f] fill];
	});
	return image;
}

+ (UIColor *)discardColour {
	return [UIColor colorWithRed:0.784f green:0.145f blue:0.114f alpha:1.0f];
}

+ (UIImage *)plateNamed:(NSString *)name tint:(UIColor *)tint {
	UIImage *art = [UIImage imageNamed:name];
	if (art == nil)
		return nil;
	UIImage *plate = art;
	if (tint != nil) {
		CGSize size = art.size;
		plate = TGRenderImage(size, NO, art.scale, ^{
			CGContextRef context = UIGraphicsGetCurrentContext();
			[art drawAtPoint:CGPointZero];
			CGContextSetBlendMode(context, kCGBlendModeColor);
			[tint setFill];
			CGContextFillRect(context, CGRectMake(0, 0, size.width, size.height));
			[art drawAtPoint:CGPointZero blendMode:kCGBlendModeDestinationIn alpha:1.0f];
		});
	}
	return [plate stretchableImageWithLeftCapWidth:(int)(art.size.width / 2)
									  topCapHeight:0];
}

@end
