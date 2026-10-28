#import "tg_flatten_app_settings_tests.h"
#import "../../src/Wire/Flatten/TGFlattenAppSettings.h"
#import "TDBackground.h"
#import "TDBackgroundFill.h"
#import "TDBackgroundFillFreeformGradient.h"
#import "TDBackgroundFillGradient.h"
#import "TDBackgroundFillSolid.h"
#import "TDBackgroundType.h"
#import "TDBackgroundTypeFill.h"
#import "TDBackgroundTypePattern.h"
#import "TDBackgroundTypeWallpaper.h"
#import "TDThemeSettings.h"
#import "TDWebDomainException.h"
#import <Foundation/Foundation.h>

TGTestOutcome TGFlattenAppSettingsTestApplyFillAndFillFromRowRoundTripSolid(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDBackgroundFill *fill = [TDBackgroundFill objectWithJSON:@{@"@type" : @"backgroundFillSolid", @"color" : @123456}];
	NSMutableDictionary *row = [NSMutableDictionary dictionary];
	TGASApplyFill(row, fill);

	TGTestExpectEqualInteger(&outcome, [row[@"topColor"] integerValue], 123456,
			"a solid fill must flatten to a row whose topColor is the fill's color");
	TGTestExpectEqualInteger(&outcome, [row[@"bottomColor"] integerValue], 123456,
			"a solid fill must flatten to a row whose bottomColor equals its topColor");

	TDBackgroundFill *rebuilt = TGASFillFromRow(row);

	TGTestExpectTrue(&outcome, rebuilt.kind == TDBackgroundFillKindBackgroundFillSolid,
			"a row with equal top and bottom colors must round-trip back to a solid fill");
	TGTestExpectEqualInteger(&outcome, ((TDBackgroundFillSolid *)rebuilt).color, 123456,
			"the rebuilt solid fill's color must match the original fill's color");

	return outcome;
}

TGTestOutcome TGFlattenAppSettingsTestApplyFillAndFillFromRowRoundTripGradient(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDBackgroundFill *fill = [TDBackgroundFill objectWithJSON:@{@"@type" : @"backgroundFillGradient",
		@"top_color" : @111,
		@"bottom_color" : @222,
		@"rotation_angle" : @90}];
	NSMutableDictionary *row = [NSMutableDictionary dictionary];
	TGASApplyFill(row, fill);

	TGTestExpectEqualInteger(&outcome, [row[@"topColor"] integerValue], 111,
			"a gradient fill must flatten to a row whose topColor is the fill's top_color");
	TGTestExpectEqualInteger(&outcome, [row[@"bottomColor"] integerValue], 222,
			"a gradient fill must flatten to a row whose bottomColor is the fill's bottom_color");
	TGTestExpectEqualInteger(&outcome, [row[@"rotation"] integerValue], 90,
			"a gradient fill must flatten to a row whose rotation is the fill's rotation_angle");

	TDBackgroundFill *rebuilt = TGASFillFromRow(row);
	TDBackgroundFillGradient *gradient = (TDBackgroundFillGradient *)rebuilt;

	TGTestExpectTrue(&outcome, rebuilt.kind == TDBackgroundFillKindBackgroundFillGradient,
			"a row with distinct top and bottom colors must round-trip back to a gradient fill");
	TGTestExpectEqualInteger(&outcome, gradient.topColor, 111,
			"the rebuilt gradient fill's top color must match the original fill's top_color");
	TGTestExpectEqualInteger(&outcome, gradient.bottomColor, 222,
			"the rebuilt gradient fill's bottom color must match the original fill's bottom_color");
	TGTestExpectEqualInteger(&outcome, gradient.rotationAngle, 90,
			"the rebuilt gradient fill's rotation must match the original fill's rotation, already a multiple of 45");

	return outcome;
}

TGTestOutcome TGFlattenAppSettingsTestApplyFillAndFillFromRowRoundTripFreeformGradient(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDBackgroundFill *fill = [TDBackgroundFill objectWithJSON:@{@"@type" : @"backgroundFillFreeformGradient",
		@"colors" : @[@10, @20, @30, @40]}];
	NSMutableDictionary *row = [NSMutableDictionary dictionary];
	TGASApplyFill(row, fill);

	TGTestExpectEqualInteger(&outcome, [row[@"topColor"] integerValue], 10,
			"a freeform gradient fill must flatten to a row whose topColor is the first color");
	TGTestExpectEqualInteger(&outcome, [row[@"bottomColor"] integerValue], 40,
			"a freeform gradient fill must flatten to a row whose bottomColor is the last color");

	TDBackgroundFill *rebuilt = TGASFillFromRow(row);
	TDBackgroundFillGradient *gradient = (TDBackgroundFillGradient *)rebuilt;

	TGTestExpectTrue(&outcome, rebuilt.kind == TDBackgroundFillKindBackgroundFillGradient,
			"a freeform gradient's flattened row must round-trip back to a plain two-stop gradient fill");
	TGTestExpectEqualInteger(&outcome, gradient.topColor, 10,
			"the rebuilt gradient's top color must be the freeform gradient's first color");
	TGTestExpectEqualInteger(&outcome, gradient.bottomColor, 40,
			"the rebuilt gradient's bottom color must be the freeform gradient's last color");
	TGTestExpectEqualInteger(&outcome, gradient.rotationAngle, 0,
			"a freeform gradient carries no rotation, so the rebuilt gradient's rotation must default to 0");

	return outcome;
}

TGTestOutcome TGFlattenAppSettingsTestFillFromRowNormalizesAngleAtBoundaries(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	struct {
		NSInteger input;
		NSInteger expected;
	} cases[] = {
		{0, 0},
		{44, 0},
		{45, 45},
		{46, 45},
		{359, 315},
		{360, 0},
		{361, 0},
		{-1, 315},
		{-44, 315},
		{-45, 315},
	};

	for (size_t i = 0; i < sizeof(cases) / sizeof(cases[0]); i++) {
		NSDictionary *row = @{@"topColor" : @1, @"bottomColor" : @2, @"rotation" : @(cases[i].input)};
		TDBackgroundFillGradient *fill = (TDBackgroundFillGradient *)TGASFillFromRow(row);
		TGTestExpectEqualInteger(&outcome, fill.rotationAngle, cases[i].expected,
				"a rotation angle must wrap modulo 360 and snap down to the nearest multiple of 45");
	}

	return outcome;
}

TGTestOutcome TGFlattenAppSettingsTestBackgroundRowClassifiesWallpaperKind(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDBackground *background = [TDBackground objectWithJSON:@{
		@"@type" : @"background",
		@"id" : @12345,
		@"name" : @"Nice Wallpaper",
		@"is_dark" : @YES,
		@"is_default" : @NO,
		@"document" : @{
			@"@type" : @"document",
			@"document" : @{@"@type" : @"file", @"id" : @111},
			@"thumbnail" : @{@"@type" : @"thumbnail", @"file" : @{@"@type" : @"file", @"id" : @222}},
		},
		@"type" : @{
			@"@type" : @"backgroundTypeWallpaper",
			@"is_blurred" : @YES,
			@"is_moving" : @NO,
		},
	}];

	NSDictionary *row = TGASBackgroundRow(background);

	TGTestExpectTrue(&outcome, [row[@"id"] isEqualToString:@"12345"],
			"a numeric TDLib background id must flatten to its string form");
	TGTestExpectTrue(&outcome, [row[@"name"] isEqualToString:@"Nice Wallpaper"],
			"the row's name must round-trip from the background's name");
	TGTestExpectTrue(&outcome, [row[@"isDark"] boolValue],
			"the row's isDark must round-trip from is_dark");
	TGTestExpectTrue(&outcome, ![row[@"isDefault"] boolValue],
			"the row's isDefault must round-trip from is_default");
	TGTestExpectEqualInteger(&outcome, [row[@"fileId"] integerValue], 111,
			"the row's fileId must come from document.document.id");
	TGTestExpectEqualInteger(&outcome, [row[@"thumbFileId"] integerValue], 222,
			"the row's thumbFileId must come from document.thumbnail.file.id");
	TGTestExpectTrue(&outcome, [row[@"kind"] isEqualToString:@"wallpaper"],
			"backgroundTypeWallpaper must classify as the wallpaper kind");
	TGTestExpectTrue(&outcome, [row[@"isBlurred"] boolValue],
			"the row's isBlurred must round-trip from type.is_blurred");
	TGTestExpectTrue(&outcome, ![row[@"isMoving"] boolValue],
			"the row's isMoving must round-trip from type.is_moving");
	TGTestExpectTrue(&outcome, row[@"intensity"] == nil,
			"a wallpaper type carries no intensity, so the row must not fabricate one");

	return outcome;
}

TGTestOutcome TGFlattenAppSettingsTestBackgroundRowClassifiesPatternKind(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDBackground *background = [TDBackground objectWithJSON:@{
		@"@type" : @"background",
		@"id" : @1,
		@"type" : @{
			@"@type" : @"backgroundTypePattern",
			@"intensity" : @70,
			@"is_inverted" : @YES,
			@"is_moving" : @YES,
			@"fill" : @{@"@type" : @"backgroundFillSolid", @"color" : @654321},
		},
	}];

	NSDictionary *row = TGASBackgroundRow(background);

	TGTestExpectTrue(&outcome, [row[@"kind"] isEqualToString:@"pattern"],
			"backgroundTypePattern must classify as the pattern kind");
	TGTestExpectEqualInteger(&outcome, [row[@"intensity"] integerValue], 70,
			"the row's intensity must round-trip from type.intensity");
	TGTestExpectTrue(&outcome, [row[@"isInverted"] boolValue],
			"the row's isInverted must round-trip from type.is_inverted");
	TGTestExpectTrue(&outcome, [row[@"isMoving"] boolValue],
			"the row's isMoving must round-trip from type.is_moving");
	TGTestExpectEqualInteger(&outcome, [row[@"topColor"] integerValue], 654321,
			"the pattern's nested fill must still be flattened onto the row");
	TGTestExpectEqualInteger(&outcome, [row[@"bottomColor"] integerValue], 654321,
			"the pattern's nested solid fill must produce equal top and bottom colors");

	return outcome;
}

TGTestOutcome TGFlattenAppSettingsTestBackgroundRowClassifiesFillKind(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDBackground *background = [TDBackground objectWithJSON:@{
		@"@type" : @"background",
		@"id" : @2,
		@"type" : @{
			@"@type" : @"backgroundTypeFill",
			@"fill" : @{@"@type" : @"backgroundFillGradient",
				@"top_color" : @111,
				@"bottom_color" : @222,
				@"rotation_angle" : @90},
		},
	}];

	NSDictionary *row = TGASBackgroundRow(background);

	TGTestExpectTrue(&outcome, [row[@"kind"] isEqualToString:@"fill"],
			"backgroundTypeFill must classify as the fill kind");
	TGTestExpectEqualInteger(&outcome, [row[@"topColor"] integerValue], 111,
			"the fill kind's topColor must come from the nested fill's top_color");
	TGTestExpectEqualInteger(&outcome, [row[@"bottomColor"] integerValue], 222,
			"the fill kind's bottomColor must come from the nested fill's bottom_color");
	TGTestExpectEqualInteger(&outcome, [row[@"rotation"] integerValue], 90,
			"the fill kind's rotation must come from the nested fill's rotation_angle");

	return outcome;
}

TGTestOutcome TGFlattenAppSettingsTestBackgroundRowClassifiesThemeKind(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDBackground *background = [TDBackground objectWithJSON:@{
		@"@type" : @"background",
		@"id" : @3,
		@"type" : @{@"@type" : @"backgroundTypeChatTheme", @"theme_name" : @"classic"},
	}];

	NSDictionary *row = TGASBackgroundRow(background);

	TGTestExpectTrue(&outcome, [row[@"kind"] isEqualToString:@"theme"],
			"backgroundTypeChatTheme must classify as the theme kind");

	return outcome;
}

TGTestOutcome TGFlattenAppSettingsTestBackgroundRowReturnsNilForNilInput(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGASBackgroundRow(nil) == nil,
			"a nil background must flatten to nil, not crash or fabricate a row");

	return outcome;
}

TGTestOutcome TGFlattenAppSettingsTestBackgroundTypeForKindReturnsPatternType(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDBackgroundType *type = TGASBackgroundTypeForKind(@"pattern");
	TDBackgroundTypePattern *pattern = (TDBackgroundTypePattern *)type;

	TGTestExpectTrue(&outcome, type.kind == TDBackgroundTypeKindBackgroundTypePattern,
			"the pattern kind must produce a backgroundTypePattern type object");
	TGTestExpectEqualInteger(&outcome, pattern.intensity, 50,
			"the default pattern type object must carry the default intensity of 50");
	TGTestExpectTrue(&outcome, pattern.fill.kind == TDBackgroundFillKindBackgroundFillSolid,
			"the default pattern type object must carry a solid placeholder fill");

	return outcome;
}

TGTestOutcome TGFlattenAppSettingsTestBackgroundTypeForKindReturnsFillType(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDBackgroundType *type = TGASBackgroundTypeForKind(@"fill");

	TGTestExpectTrue(&outcome, type.kind == TDBackgroundTypeKindBackgroundTypeFill,
			"the fill kind must produce a backgroundTypeFill type object");
	TGTestExpectTrue(&outcome, ((TDBackgroundTypeFill *)type).fill.kind == TDBackgroundFillKindBackgroundFillSolid,
			"the default fill type object must carry a solid placeholder fill");

	return outcome;
}

TGTestOutcome TGFlattenAppSettingsTestBackgroundTypeForKindFallsBackToWallpaperType(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDBackgroundType *wallpaperType = TGASBackgroundTypeForKind(@"wallpaper");
	TDBackgroundType *unknownType = TGASBackgroundTypeForKind(@"theme");
	TDBackgroundType *nilType = TGASBackgroundTypeForKind(nil);

	TGTestExpectTrue(&outcome, wallpaperType.kind == TDBackgroundTypeKindBackgroundTypeWallpaper,
			"the wallpaper kind must produce a backgroundTypeWallpaper type object");
	TGTestExpectTrue(&outcome, unknownType.kind == TDBackgroundTypeKindBackgroundTypeWallpaper,
			"a kind other than pattern or fill must fall back to backgroundTypeWallpaper");
	TGTestExpectTrue(&outcome, nilType.kind == TDBackgroundTypeKindBackgroundTypeWallpaper,
			"a nil kind must fall back to backgroundTypeWallpaper, not crash");

	return outcome;
}

TGTestOutcome TGFlattenAppSettingsTestWebDomainExceptionsParsesRealisticList(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *raw = @[
		[TDWebDomainException objectWithJSON:@{@"@type" : @"webDomainException",
			@"domain" : @"example.com", @"url" : @"https://example.com", @"title" : @"Example"}],
		[TDWebDomainException objectWithJSON:@{@"@type" : @"webDomainException",
			@"domain" : @"foo.example.org", @"url" : @"https://foo.example.org", @"title" : @"Foo"}],
		[TDWebDomainException objectWithJSON:@{@"@type" : @"webDomainException",
			@"url" : @"https://no-domain.example.com", @"title" : @"Missing"}],
	];

	NSArray *exceptions = TGASWebDomainExceptions(raw);

	TGTestExpectEqualInteger(&outcome, exceptions.count, 2,
			"an entry missing a domain must be skipped");
	TGTestExpectTrue(&outcome, [exceptions[0][@"domain"] isEqualToString:@"example.com"],
			"the first surviving exception's domain must round-trip verbatim");
	TGTestExpectTrue(&outcome, [exceptions[0][@"url"] isEqualToString:@"https://example.com"],
			"the first surviving exception's url must round-trip verbatim");
	TGTestExpectTrue(&outcome, [exceptions[0][@"title"] isEqualToString:@"Example"],
			"the first surviving exception's title must round-trip verbatim");
	TGTestExpectTrue(&outcome, [exceptions[1][@"domain"] isEqualToString:@"foo.example.org"],
			"the second surviving exception's domain must round-trip verbatim");

	return outcome;
}

TGTestOutcome TGFlattenAppSettingsTestWebDomainExceptionsReturnsEmptyForEmptyInput(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectEqualInteger(&outcome, TGASWebDomainExceptions(nil).count, 0,
			"a nil exception list must flatten to an empty array, not nil or a crash");
	TGTestExpectEqualInteger(&outcome, TGASWebDomainExceptions(@[]).count, 0,
			"an already-empty exception list must flatten to an empty array");

	return outcome;
}

TGTestOutcome TGFlattenAppSettingsTestThemeColoursFromSettingsExtractsAccentAndOutgoingFill(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDThemeSettings *settings = [TDThemeSettings objectWithJSON:@{
		@"@type" : @"themeSettings",
		@"accent_color" : @0xff5a3c,
		@"outgoing_message_fill" : @{@"@type" : @"backgroundFillSolid", @"color" : @0x2ea6ff},
	}];

	NSDictionary *colours = TGASThemeColoursFromSettings(settings);

	TGTestExpectEqualInteger(&outcome, [colours[@"accentColour"] integerValue], 0xff5a3c,
			"the theme's accent_color must flatten straight into accentColour");
	TGTestExpectEqualInteger(&outcome, [colours[@"bubbleMineColour"] integerValue], 0x2ea6ff,
			"a solid outgoing_message_fill's color must flatten into bubbleMineColour");

	return outcome;
}

TGTestOutcome TGFlattenAppSettingsTestThemeColoursFromSettingsIgnoresGradientBottomColour(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDThemeSettings *settings = [TDThemeSettings objectWithJSON:@{
		@"@type" : @"themeSettings",
		@"accent_color" : @0x112233,
		@"outgoing_message_fill" : @{@"@type" : @"backgroundFillGradient",
			@"top_color" : @111,
			@"bottom_color" : @222,
			@"rotation_angle" : @90},
	}];

	NSDictionary *colours = TGASThemeColoursFromSettings(settings);

	TGTestExpectEqualInteger(&outcome, [colours[@"bubbleMineColour"] integerValue], 111,
			"a gradient outgoing_message_fill must flatten to its top_color, since bubbles in this "
			"client are drawn as a single flat colour");
	TGTestExpectEqualInteger(&outcome, [colours[@"accentColour"] integerValue], 0x112233,
			"the accent must still flatten next to a gradient outgoing fill");

	return outcome;
}

TGTestOutcome TGFlattenAppSettingsTestThemeColoursFromSettingsReturnsNilWithoutUsableFields(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGASThemeColoursFromSettings(nil) == nil,
			"nil settings must flatten to nil, not crash or fabricate a row");

	TDThemeSettings *accentOnly = [TDThemeSettings objectWithJSON:@{@"@type" : @"themeSettings", @"accent_color" : @5}];
	NSDictionary *colours = TGASThemeColoursFromSettings(accentOnly);

	TGTestExpectTrue(&outcome, colours[@"bubbleMineColour"] == nil,
			"settings without an outgoing_message_fill must not fabricate a bubble colour");

	return outcome;
}
