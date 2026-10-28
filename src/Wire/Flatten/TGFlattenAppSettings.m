#import "TGFlattenAppSettings.h"
#import "TDBackground.h"
#import "TDBackgroundFill.h"
#import "TDBackgroundFillFreeformGradient.h"
#import "TDBackgroundFillGradient.h"
#import "TDBackgroundFillSolid.h"
#import "TDBackgroundType.h"
#import "TDBackgroundTypeFill.h"
#import "TDBackgroundTypePattern.h"
#import "TDBackgroundTypeWallpaper.h"
#import "TDDocument.h"
#import "TDFile.h"
#import "TDThemeSettings.h"
#import "TDThumbnail.h"
#import "TDWebDomainException.h"

void TGASApplyFill(NSMutableDictionary *out, TDBackgroundFill *fill) {
	switch (fill.kind) {
		case TDBackgroundFillKindBackgroundFillSolid: {
			int32_t color = ((TDBackgroundFillSolid *)fill).color;
			out[@"topColor"] = @(color);
			out[@"bottomColor"] = @(color);
			return;
		}
		case TDBackgroundFillKindBackgroundFillGradient: {
			TDBackgroundFillGradient *gradient = (TDBackgroundFillGradient *)fill;
			out[@"topColor"] = @(gradient.topColor);
			out[@"bottomColor"] = @(gradient.bottomColor);
			out[@"rotation"] = @(gradient.rotationAngle);
			return;
		}
		case TDBackgroundFillKindBackgroundFillFreeformGradient: {
			NSArray<NSNumber *> *colors = ((TDBackgroundFillFreeformGradient *)fill).colors;
			if (colors.count) {
				out[@"topColor"] = colors.firstObject;
				out[@"bottomColor"] = colors.lastObject;
			}
			return;
		}
		default:
			return;
	}
}

NSDictionary *TGASBackgroundRow(TDBackground *background) {
	if (!background)
		return nil;
	NSMutableDictionary *out = [NSMutableDictionary dictionary];
	out[@"id"] = [NSString stringWithFormat:@"%lld", background.identifier];
	out[@"name"] = background.name ?: @"";
	out[@"isDark"] = @(background.isDark);
	out[@"isDefault"] = @(background.isDefault);

	TDFile *file = background.document.document;
	if (file)
		out[@"fileId"] = @(file.identifier);
	TDFile *thumbnail = background.document.thumbnail.file;
	if (thumbnail)
		out[@"thumbFileId"] = @(thumbnail.identifier);

	TDBackgroundType *type = background.type;
	NSString *kind = @"wallpaper";
	TDBackgroundFill *fill = nil;
	BOOL isBlurred = NO;
	BOOL isMoving = NO;
	BOOL isInverted = NO;
	switch (type.kind) {
		case TDBackgroundTypeKindBackgroundTypePattern: {
			TDBackgroundTypePattern *pattern = (TDBackgroundTypePattern *)type;
			kind = @"pattern";
			fill = pattern.fill;
			isMoving = pattern.isMoving;
			isInverted = pattern.isInverted;
			out[@"intensity"] = @(pattern.intensity);
			break;
		}
		case TDBackgroundTypeKindBackgroundTypeFill:
			kind = @"fill";
			fill = ((TDBackgroundTypeFill *)type).fill;
			break;
		case TDBackgroundTypeKindBackgroundTypeChatTheme:
			kind = @"theme";
			break;
		case TDBackgroundTypeKindBackgroundTypeWallpaper: {
			TDBackgroundTypeWallpaper *wallpaper = (TDBackgroundTypeWallpaper *)type;
			isBlurred = wallpaper.isBlurred;
			isMoving = wallpaper.isMoving;
			break;
		}
		default:
			break;
	}
	out[@"kind"] = kind;
	out[@"isBlurred"] = @(isBlurred);
	out[@"isMoving"] = @(isMoving);
	out[@"isInverted"] = @(isInverted);
	TGASApplyFill(out, fill);
	return out;
}

int32_t TGASNormalizedRotationAngle(NSInteger rotation) {
	NSInteger angle = rotation % 360;
	if (angle < 0)
		angle += 360;
	return (int32_t)((angle / 45) * 45);
}

TDBackgroundFill *TGASFillFromRow(NSDictionary *row) {
	NSNumber *top = row[@"topColor"];
	NSNumber *bottom = row[@"bottomColor"];
	int32_t topColor = [top isKindOfClass:NSNumber.class] ? top.intValue : 0;
	int32_t bottomColor = [bottom isKindOfClass:NSNumber.class] ? bottom.intValue : topColor;
	if (topColor == bottomColor)
		return [[TDBackgroundFillSolid alloc] initWithColor:topColor];
	NSInteger rotation = [row[@"rotation"] isKindOfClass:NSNumber.class] ? [row[@"rotation"] integerValue] : 0;
	return [[TDBackgroundFillGradient alloc] initWithTopColor:topColor
												  bottomColor:bottomColor
												rotationAngle:TGASNormalizedRotationAngle(rotation)];
}

TDBackgroundType *TGASBackgroundTypeForKind(NSString *kind) {
	if ([kind isEqualToString:@"pattern"])
		return [[TDBackgroundTypePattern alloc] initWithFill:[[TDBackgroundFillSolid alloc] initWithColor:0]
												   intensity:50
												  isInverted:NO
													isMoving:NO];
	if ([kind isEqualToString:@"fill"])
		return [[TDBackgroundTypeFill alloc] initWithFill:[[TDBackgroundFillSolid alloc] initWithColor:0]];
	return [[TDBackgroundTypeWallpaper alloc] initWithIsBlurred:NO isMoving:NO];
}

NSDictionary *TGASThemeColoursFromSettings(TDThemeSettings *settings) {
	if (!settings)
		return nil;
	NSMutableDictionary *colours = [NSMutableDictionary dictionary];
	colours[@"accentColour"] = @(settings.accentColor);
	NSMutableDictionary *fillRow = [NSMutableDictionary dictionary];
	TGASApplyFill(fillRow, settings.outgoingMessageFill);
	if (fillRow[@"topColor"])
		colours[@"bubbleMineColour"] = fillRow[@"topColor"];
	return colours;
}

NSArray *TGASWebDomainExceptions(NSArray<TDWebDomainException *> *exceptions) {
	NSMutableArray *out = [NSMutableArray array];
	for (TDWebDomainException *exception in exceptions) {
		if (!exception.domain.length)
			continue;
		[out addObject:@{
			@"url" : exception.url ?: @"",
			@"domain" : exception.domain,
			@"title" : exception.title ?: @"",
		}];
	}
	return out;
}
