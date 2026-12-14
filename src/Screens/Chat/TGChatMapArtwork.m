#import "TGChatMapArtwork.h"
#import "TGImageRender.h"

const CGFloat TGChatMapPinSide = 26.0f;

static const CGFloat kTGChatMapPinBelowCentre = 8.0f;

CGPoint TGChatMapPinTip(CGSize cardSize) {
	return CGPointMake(cardSize.width / 2, cardSize.height / 2 + kTGChatMapPinBelowCentre);
}

void TGChatMapDrawPin(CGContextRef ctx, CGPoint tip, CGFloat side) {
	CGFloat headRadius = side * 0.30f;
	CGPoint head = CGPointMake(tip.x, tip.y - side * 0.66f);

	CGContextSaveGState(ctx);
	CGContextSetRGBFillColor(ctx, 0.0f, 0.0f, 0.0f, 0.18f);
	CGContextFillEllipseInRect(ctx, CGRectMake(tip.x - side * 0.26f, tip.y - side * 0.06f, side * 0.52f, side * 0.16f));

	CGContextSetRGBFillColor(ctx, 0.90f, 0.22f, 0.20f, 1.0f);
	CGContextMoveToPoint(ctx, tip.x, tip.y);
	CGContextAddQuadCurveToPoint(ctx, head.x - headRadius * 0.9f, head.y + headRadius * 0.8f,
		head.x - headRadius, head.y);
	CGContextAddArc(ctx, head.x, head.y, headRadius, (CGFloat)M_PI, (CGFloat)(2 * M_PI), 0);
	CGContextAddQuadCurveToPoint(ctx, head.x + headRadius * 0.9f, head.y + headRadius * 0.8f,
		tip.x, tip.y);
	CGContextClosePath(ctx);
	CGContextFillPath(ctx);

	CGContextSetRGBFillColor(ctx, 1.0f, 1.0f, 1.0f, 1.0f);
	CGContextFillEllipseInRect(ctx, CGRectMake(head.x - headRadius * 0.38f, head.y - headRadius * 0.38f, headRadius * 0.76f, headRadius * 0.76f));
	CGContextRestoreGState(ctx);
}

UIImage *TGChatMapCardWithPin(UIImage *tile, CGSize points) {
	if (!tile || points.width < 1 || points.height < 1)
		return tile;
	UIImage *card = TGRenderImage(points, YES, 0, ^{
		[tile drawInRect:CGRectMake(0, 0, points.width, points.height)];
		TGChatMapDrawPin(UIGraphicsGetCurrentContext(), TGChatMapPinTip(points), TGChatMapPinSide);
	});
	return card ?: tile;
}

UIImage *TGChatMapCardForCoordinates(double latitude, double longitude, CGSize size) {
	UIImage *card = TGRenderImage(size, YES, 0, ^{
		CGContextRef ctx = UIGraphicsGetCurrentContext();

		CGContextSetRGBFillColor(ctx, 0.90f, 0.91f, 0.87f, 1.0f);
		CGContextFillRect(ctx, CGRectMake(0, 0, size.width, size.height));

		CGContextSetRGBStrokeColor(ctx, 1.0f, 1.0f, 1.0f, 1.0f);
		CGContextSetLineWidth(ctx, 6);
		double seed = fabs(latitude * 1000 + longitude * 1000);
		for (NSInteger i = 0; i < 3; i++) {
			double y = 20 + fmod(seed * (i + 3), 90);
			CGContextMoveToPoint(ctx, 0, y);
			CGContextAddLineToPoint(ctx, size.width, y - 12 + fmod(seed * (i + 1), 24));
			CGContextStrokePath(ctx);

			double x = 20 + fmod(seed * (i + 5), 180);
			CGContextMoveToPoint(ctx, x, 0);
			CGContextAddLineToPoint(ctx, x - 10 + fmod(seed * (i + 2), 20), size.height);
			CGContextStrokePath(ctx);
		}

		CGContextSetRGBFillColor(ctx, 0.78f, 0.86f, 0.74f, 1.0f);
		CGContextFillEllipseInRect(ctx, CGRectMake(fmod(seed, 120), fmod(seed, 60), 70, 44));

		TGChatMapDrawPin(ctx, TGChatMapPinTip(size), TGChatMapPinSide);

		NSString *coords = [NSString stringWithFormat:@"%.4f, %.4f", latitude, longitude];
		CGContextSetRGBFillColor(ctx, 0.25f, 0.27f, 0.24f, 1.0f);
		[coords drawAtPoint:CGPointMake(8, size.height - 18)
				   withFont:[UIFont systemFontOfSize:12]];
	});
	return card;
}
