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

TGTestOutcome TGFlattenAppSettingsTestFillEndsReadsSolidAsEqualEnds(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDBackgroundFill *fill = [TDBackgroundFill objectWithJSON:@{@"@type" : @"backgroundFillSolid", @"color" : @123456}];
	int32_t top = 0;
	int32_t bottom = 0;
	NSInteger rotation = 9;

	TGTestExpectTrue(&outcome, TGASFillEnds(fill, &top, &bottom, &rotation),
		"a solid fill must report its ends");
	TGTestExpectEqualInteger(&outcome, top, 123456, "a solid fill's top end must be its color");
	TGTestExpectEqualInteger(&outcome, bottom, 123456, "a solid fill's bottom end must be its color");
	TGTestExpectEqualInteger(&outcome, rotation, 0, "a solid fill must have no rotation");

	return outcome;
}

TGTestOutcome TGFlattenAppSettingsTestFillEndsReadsGradientEndsAndRotation(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDBackgroundFill *fill = [TDBackgroundFill objectWithJSON:@{
		@"@type" : @"backgroundFillGradient",
		@"top_color" : @0x112233,
		@"bottom_color" : @0x445566,
		@"rotation_angle" : @90,
	}];
	int32_t top = 0;
	int32_t bottom = 0;
	NSInteger rotation = 0;

	TGTestExpectTrue(&outcome, TGASFillEnds(fill, &top, &bottom, &rotation),
		"a gradient fill must report its ends");
	TGTestExpectEqualInteger(&outcome, top, 0x112233, "a gradient's top end must be its top color");
	TGTestExpectEqualInteger(&outcome, bottom, 0x445566, "a gradient's bottom end must be its bottom color");
	TGTestExpectEqualInteger(&outcome, rotation, 90, "a gradient's rotation must come through unchanged");

	return outcome;
}

TGTestOutcome TGFlattenAppSettingsTestFillEndsUsesFirstAndLastOfFreeformGradient(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDBackgroundFill *fill = [TDBackgroundFill objectWithJSON:@{
		@"@type" : @"backgroundFillFreeformGradient",
		@"colors" : @[ @0x010203, @0x0a0b0c, @0x101112 ],
	}];
	int32_t top = 0;
	int32_t bottom = 0;
	NSInteger rotation = 0;

	TGTestExpectTrue(&outcome, TGASFillEnds(fill, &top, &bottom, &rotation),
		"a freeform gradient with colours must report its ends");
	TGTestExpectEqualInteger(&outcome, top, 0x010203, "a freeform gradient's top end must be its first colour");
	TGTestExpectEqualInteger(&outcome, bottom, 0x101112, "a freeform gradient's bottom end must be its last colour");

	return outcome;
}

TGTestOutcome TGFlattenAppSettingsTestFillEndsRefusesMissingFill(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	int32_t top = 0;
	int32_t bottom = 0;
	NSInteger rotation = 0;

	TGTestExpectTrue(&outcome, !TGASFillEnds(nil, &top, &bottom, &rotation),
		"a nil fill must not report ends");

	return outcome;
}

TGTestOutcome TGFlattenAppSettingsTestBackgroundFillReadsPatternAndFillOnly(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDBackground *pattern = [TDBackground objectWithJSON:@{
		@"@type" : @"background",
		@"id" : @7,
		@"name" : @"Pattern",
		@"is_dark" : @NO,
		@"is_default" : @NO,
		@"type" : @{
			@"@type" : @"backgroundTypePattern",
			@"fill" : @{@"@type" : @"backgroundFillSolid", @"color" : @42},
			@"intensity" : @50,
			@"is_inverted" : @NO,
			@"is_moving" : @NO,
		},
	}];
	TDBackground *wallpaper = [TDBackground objectWithJSON:@{
		@"@type" : @"background",
		@"id" : @8,
		@"name" : @"Photo",
		@"is_dark" : @NO,
		@"is_default" : @NO,
		@"type" : @{@"@type" : @"backgroundTypeWallpaper", @"is_blurred" : @NO, @"is_moving" : @NO},
	}];

	TDBackgroundFill *fill = TGASBackgroundFill(pattern);
	TGTestExpectTrue(&outcome, fill.kind == TDBackgroundFillKindBackgroundFillSolid,
		"a pattern background must expose its fill");
	TGTestExpectEqualInteger(&outcome, ((TDBackgroundFillSolid *)fill).color, 42,
		"the pattern's fill must be the one it was built with");
	TGTestExpectTrue(&outcome, TGASBackgroundFill(wallpaper) == nil,
		"a photo wallpaper has no fill to expose");
	TGTestExpectTrue(&outcome, TGASBackgroundFill(nil) == nil,
		"a nil background has no fill");

	return outcome;
}

TGTestOutcome TGFlattenAppSettingsTestIsBlurredOnlyForBlurredWallpaper(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDBackground *blurred = [TDBackground objectWithJSON:@{
		@"@type" : @"background",
		@"id" : @1,
		@"name" : @"Blurred",
		@"is_dark" : @NO,
		@"is_default" : @NO,
		@"type" : @{@"@type" : @"backgroundTypeWallpaper", @"is_blurred" : @YES, @"is_moving" : @NO},
	}];
	TDBackground *sharp = [TDBackground objectWithJSON:@{
		@"@type" : @"background",
		@"id" : @2,
		@"name" : @"Sharp",
		@"is_dark" : @NO,
		@"is_default" : @NO,
		@"type" : @{@"@type" : @"backgroundTypeWallpaper", @"is_blurred" : @NO, @"is_moving" : @NO},
	}];

	TGTestExpectTrue(&outcome, TGASIsBlurred(blurred), "a blurred wallpaper must read as blurred");
	TGTestExpectTrue(&outcome, !TGASIsBlurred(sharp), "a sharp wallpaper must not read as blurred");
	TGTestExpectTrue(&outcome, !TGASIsBlurred(nil), "a nil background must not read as blurred");

	return outcome;
}

TGTestOutcome TGFlattenAppSettingsTestBackgroundIdentifierIsDecimalString(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDBackground *background = [TDBackground objectWithJSON:@{
		@"@type" : @"background",
		@"id" : @12345,
		@"name" : @"Nice Wallpaper",
		@"is_dark" : @YES,
		@"is_default" : @NO,
	}];

	TGTestExpectTrue(&outcome, [TGASBackgroundIdentifier(background) isEqualToString:@"12345"],
		"the background identifier must be its decimal id, the form the theme stores as the default background");

	return outcome;
}

TGTestOutcome TGFlattenAppSettingsTestNormalizedRotationAngleSnapsToFortyFiveDegrees(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectEqualInteger(&outcome, TGASNormalizedRotationAngle(0), 0, "zero must stay zero");
	TGTestExpectEqualInteger(&outcome, TGASNormalizedRotationAngle(44), 0, "an angle under 45 must round down to zero");
	TGTestExpectEqualInteger(&outcome, TGASNormalizedRotationAngle(46), 45, "an angle past 45 must snap to 45");
	TGTestExpectEqualInteger(&outcome, TGASNormalizedRotationAngle(360), 0, "a full turn must wrap to zero");
	TGTestExpectEqualInteger(&outcome, TGASNormalizedRotationAngle(-45), 315, "a negative angle must wrap into the positive range");
	TGTestExpectEqualInteger(&outcome, TGASNormalizedRotationAngle(719), 315, "an angle past two turns must wrap before snapping");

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
