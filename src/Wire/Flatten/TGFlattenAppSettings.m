#import "TGFlattenAppSettings.h"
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
		default:
			return NO;
	}
}

BOOL TGASIsBlurred(TDBackground *background) {
	return background.type.kind == TDBackgroundTypeKindBackgroundTypeWallpaper && ((TDBackgroundTypeWallpaper *)background.type).isBlurred;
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

NSDictionary *TGASThemeColoursFromSettings(TDThemeSettings *settings) {
	if (!settings)
		return nil;
	NSMutableDictionary *colours = [NSMutableDictionary dictionary];
	colours[@"accentColour"] = @(settings.accentColor);
	int32_t top = 0;
	int32_t bottom = 0;
	NSInteger rotation = 0;
	if (TGASFillEnds(settings.outgoingMessageFill, &top, &bottom, &rotation))
		colours[@"bubbleMineColour"] = @(top);
	return colours;
}
