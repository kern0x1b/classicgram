#import "TGAppSettingsBackground.h"
#import "TDLib.h"

TDBackgroundFill *TGASBackgroundFill(TDBackground *background) {
	TDBackgroundType *type = background.type;
	if (type.kind == TDBackgroundTypeKindBackgroundTypePattern)
		return ((TDBackgroundTypePattern *)type).fill;
	if (type.kind == TDBackgroundTypeKindBackgroundTypeFill)
		return ((TDBackgroundTypeFill *)type).fill;
	return nil;
}

BOOL TGASFillEnds(TDBackgroundFill *fill, int32_t *top, int32_t *bottom, NSInteger *rotation) {
	*rotation = 0;
	switch (fill.kind) {
		case TDBackgroundFillKindBackgroundFillSolid:
			*top = *bottom = ((TDBackgroundFillSolid *)fill).color;
			return YES;
		case TDBackgroundFillKindBackgroundFillGradient: {
			TDBackgroundFillGradient *gradient = (TDBackgroundFillGradient *)fill;
			*top = gradient.topColor;
			*bottom = gradient.bottomColor;
			*rotation = gradient.rotationAngle;
			return YES;
		}
		case TDBackgroundFillKindBackgroundFillFreeformGradient: {
			NSArray<NSNumber *> *colors = ((TDBackgroundFillFreeformGradient *)fill).colors;
			if (!colors.count)
				return NO;
			*top = colors.firstObject.intValue;
			*bottom = colors.lastObject.intValue;
			return YES;
		}
		case TDBackgroundFillKindUnknown:
			return NO;
	}
}

BOOL TGASIsBlurred(TDBackground *background) {
	return background.type.kind == TDBackgroundTypeKindBackgroundTypeWallpaper && ((TDBackgroundTypeWallpaper *)background.type).isBlurred;
}

BOOL TGASIsFillBackground(TDBackground *background) {
	return background.type.kind == TDBackgroundTypeKindBackgroundTypeFill;
}

TDBackgroundType *TGASTypeForBackground(TDBackground *background, BOOL blurred) {
	TDBackgroundType *type = background.type;
	if (type.kind == TDBackgroundTypeKindBackgroundTypePattern || type.kind == TDBackgroundTypeKindBackgroundTypeFill)
		return type;
	BOOL isMoving = type.kind == TDBackgroundTypeKindBackgroundTypeWallpaper && ((TDBackgroundTypeWallpaper *)type).isMoving;
	return [[TDBackgroundTypeWallpaper alloc] initWithIsBlurred:blurred isMoving:isMoving];
}

NSString *TGASBackgroundIdentifier(TDBackground *background) {
	return [NSString stringWithFormat:@"%lld", background.identifier];
}

int32_t TGASNormalizedRotationAngle(NSInteger rotation) {
	NSInteger angle = rotation % 360;
	if (angle < 0)
		angle += 360;
	return (int32_t)((angle / 45) * 45);
}
