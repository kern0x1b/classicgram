#import "TGFlattenAppSettings.h"
#import "TGFlattenValues.h"
#import "TDBackgroundFill.h"
#import "TDBackgroundType.h"

static NSString *TGASIdString(id value) {
	if ([value isKindOfClass:NSString.class])
		return value;
	if ([value isKindOfClass:NSNumber.class])
		return [NSString stringWithFormat:@"%lld", TGFlattenLongLong(value)];
	return nil;
}

static NSDictionary *TGASDict(id value) {
	return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

static NSArray *TGASArray(id value) {
	return [value isKindOfClass:NSArray.class] ? value : @[];
}

static NSNumber *TGASFileId(id file) {
	NSDictionary *dict = TGASDict(file);
	id fileId = TGFlattenDictOf(dict)[@"id"];
	if ([fileId isKindOfClass:NSNumber.class])
		return fileId;
	return nil;
}

void TGASApplyFill(NSMutableDictionary *out, NSDictionary *fill) {
	if (!fill)
		return;
	NSString *type = TGFlattenStringOf(TGFlattenDictOf(fill)[@"@type"]);
	if (TDBackgroundFillKindForTypeName(type) == TDBackgroundFillKindBackgroundFillSolid) {
		id color = TGFlattenDictOf(fill)[@"color"];
		if ([color isKindOfClass:NSNumber.class]) {
			out[@"topColor"] = color;
			out[@"bottomColor"] = color;
		}
		return;
	}
	if (TDBackgroundFillKindForTypeName(type) == TDBackgroundFillKindBackgroundFillGradient) {
		if ([TGFlattenDictOf(fill)[@"top_color"] isKindOfClass:NSNumber.class])
			out[@"topColor"] = TGFlattenDictOf(fill)[@"top_color"];
		if ([TGFlattenDictOf(fill)[@"bottom_color"] isKindOfClass:NSNumber.class])
			out[@"bottomColor"] = TGFlattenDictOf(fill)[@"bottom_color"];
		if ([TGFlattenDictOf(fill)[@"rotation_angle"] isKindOfClass:NSNumber.class])
			out[@"rotation"] = TGFlattenDictOf(fill)[@"rotation_angle"];
		return;
	}
	if (TDBackgroundFillKindForTypeName(type) == TDBackgroundFillKindBackgroundFillFreeformGradient) {
		NSArray *colors = TGFlattenDictOf(fill)[@"colors"];
		if ([colors isKindOfClass:NSArray.class] && [TGFlattenCollectionOf(colors) count] > 0) {
			if ([colors[0] isKindOfClass:NSNumber.class])
				out[@"topColor"] = colors[0];
			id last = colors.lastObject;
			if ([last isKindOfClass:NSNumber.class])
				out[@"bottomColor"] = last;
		}
	}
}

NSDictionary *TGASBackgroundRow(id object) {
	NSDictionary *background = TGASDict(object);
	if (!background)
		return nil;
	NSMutableDictionary *out = [NSMutableDictionary dictionary];
	NSString *identifier = TGASIdString(TGFlattenDictOf(background)[@"id"]);
	out[@"id"] = identifier ? identifier : @"0";
	NSString *name = TGFlattenDictOf(background)[@"name"];
	out[@"name"] = [name isKindOfClass:NSString.class] ? name : @"";
	out[@"isDark"] = @(TGFlattenBool(TGFlattenDictOf(background)[@"is_dark"]));
	out[@"isDefault"] = @(TGFlattenBool(TGFlattenDictOf(background)[@"is_default"]));

	NSDictionary *document = TGASDict(TGFlattenDictOf(background)[@"document"]);
	NSNumber *fileId = TGASFileId(TGFlattenDictOf(document)[@"document"]);
	if (fileId)
		out[@"fileId"] = fileId;
	NSDictionary *thumbnail = TGASDict(TGFlattenDictOf(document)[@"thumbnail"]);
	NSNumber *thumbId = TGASFileId(TGFlattenDictOf(thumbnail)[@"file"]);
	if (thumbId)
		out[@"thumbFileId"] = thumbId;

	NSDictionary *type = TGASDict(TGFlattenDictOf(background)[@"type"]);
	NSString *typeName = TGFlattenStringOf(TGFlattenDictOf(type)[@"@type"]);
	NSString *kind = @"wallpaper";
	switch (TDBackgroundTypeKindForTypeName(typeName)) {
		case TDBackgroundTypeKindBackgroundTypePattern:
			kind = @"pattern";
			break;
		case TDBackgroundTypeKindBackgroundTypeFill:
			kind = @"fill";
			break;
		case TDBackgroundTypeKindBackgroundTypeChatTheme:
			kind = @"theme";
			break;
		case TDBackgroundTypeKindUnknown:
		case TDBackgroundTypeKindBackgroundTypeWallpaper:
			break;
	}
	out[@"kind"] = kind;
	out[@"isBlurred"] = @(TGFlattenBool(TGFlattenDictOf(type)[@"is_blurred"]));
	out[@"isMoving"] = @(TGFlattenBool(TGFlattenDictOf(type)[@"is_moving"]));
	if ([TGFlattenDictOf(type)[@"intensity"] isKindOfClass:NSNumber.class])
		out[@"intensity"] = TGFlattenDictOf(type)[@"intensity"];
	out[@"isInverted"] = @(TGFlattenBool(TGFlattenDictOf(type)[@"is_inverted"]));
	TGASApplyFill(out, TGASDict(TGFlattenDictOf(type)[@"fill"]));
	return out;
}

NSDictionary *TGASFillFromRow(NSDictionary *row) {
	NSNumber *top = TGFlattenDictOf(row)[@"topColor"];
	NSNumber *bottom = TGFlattenDictOf(row)[@"bottomColor"];
	if (![top isKindOfClass:NSNumber.class])
		top = @0;
	if (![bottom isKindOfClass:NSNumber.class])
		bottom = top;
	if (TGFlattenIntValue(top) == TGFlattenIntValue(bottom))
		return @{@"@type" : @"backgroundFillSolid",
			@"color" : @(TGFlattenIntValue(top))};
	NSInteger angle = [TGFlattenDictOf(row)[@"rotation"] isKindOfClass:NSNumber.class]
		? TGFlattenInteger(TGFlattenDictOf(row)[@"rotation"])
		: 0;
	angle %= 360;
	if (angle < 0)
		angle += 360;
	angle = (angle / 45) * 45;
	return @{@"@type" : @"backgroundFillGradient",
		@"top_color" : @(TGFlattenIntValue(top)),
		@"bottom_color" : @(TGFlattenIntValue(bottom)),
		@"rotation_angle" : @((int)angle)};
}

NSDictionary *TGASBackgroundTypeForKind(NSString *kind) {
	if ([TGFlattenStringOf(kind) isEqualToString:@"pattern"])
		return @{@"@type" : @"backgroundTypePattern",
			@"fill" : @{@"@type" : @"backgroundFillSolid", @"color" : @0},
			@"intensity" : @50,
			@"is_inverted" : @NO,
			@"is_moving" : @NO};
	if ([TGFlattenStringOf(kind) isEqualToString:@"fill"])
		return @{@"@type" : @"backgroundTypeFill",
			@"fill" : @{@"@type" : @"backgroundFillSolid", @"color" : @0}};
	return @{@"@type" : @"backgroundTypeWallpaper",
		@"is_blurred" : @NO,
		@"is_moving" : @NO};
}

NSDictionary *TGASThemeColoursFromSettings(NSDictionary *settings) {
	if (!settings)
		return nil;
	NSMutableDictionary *colours = [NSMutableDictionary dictionary];
	NSNumber *accent = [TGFlattenDictOf(settings)[@"accent_color"] isKindOfClass:NSNumber.class]
		? TGFlattenDictOf(settings)[@"accent_color"]
		: nil;
	if (accent)
		colours[@"accentColour"] = accent;
	NSMutableDictionary *fillRow = [NSMutableDictionary dictionary];
	TGASApplyFill(fillRow, TGASDict(TGFlattenDictOf(settings)[@"outgoing_message_fill"]));
	NSNumber *bubbleColour = [TGFlattenDictOf(fillRow)[@"topColor"] isKindOfClass:NSNumber.class]
		? TGFlattenDictOf(fillRow)[@"topColor"]
		: nil;
	if (bubbleColour)
		colours[@"bubbleMineColour"] = bubbleColour;
	return [TGFlattenCollectionOf(colours) count] > 0 ? colours : nil;
}

NSArray *TGASWebDomainExceptions(id rawList) {
	NSMutableArray *out = [NSMutableArray array];
	for (id raw in TGFlattenCollectionOf(TGASArray(rawList))) {
		NSDictionary *entry = TGASDict(raw);
		if (!entry)
			continue;
		NSString *domain = TGASIdString(TGFlattenDictOf(entry)[@"domain"]);
		if (!TGFlattenLength(domain))
			continue;
		[out addObject:@{
			@"url" : TGASIdString(TGFlattenDictOf(entry)[@"url"]),
			@"domain" : domain,
			@"title" : TGASIdString(TGFlattenDictOf(entry)[@"title"]),
		}];
	}
	return out;
}
