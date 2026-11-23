#import "tg_wallpaper_row_text_tests.h"
#import "TDFixtures.h"
#import "../../src/Screens/Settings/TGWallpaperRowText.h"
#import "TDBackground.h"

static NSDictionary *TGWallpaperRowTextSolid(NSInteger color) {
	return TDFixtureJSON(@"backgroundFillSolid", @{
		@"color" : @(color)});
}

static NSDictionary *TGWallpaperRowTextGradient(NSInteger top, NSInteger bottom) {
	return TDFixtureJSON(@"backgroundFillGradient", @{
		@"top_color" : @(top),
		@"bottom_color" : @(bottom),
		@"rotation_angle" : @0});
}

static NSDictionary *TGWallpaperRowTextFillType(NSDictionary *fill) {
	return TDFixtureJSON(@"backgroundTypeFill", @{ @"fill" : fill});
}

static NSDictionary *TGWallpaperRowTextPatternType(NSDictionary *fill, BOOL moving) {
	return TDFixtureJSON(@"backgroundTypePattern", @{
		@"fill" : fill,
		@"intensity" : @50,
		@"is_inverted" : @NO,
		@"is_moving" : @(moving)});
}

static NSDictionary *TGWallpaperRowTextPhotoType(BOOL blurred, BOOL moving) {
	return TDFixtureJSON(@"backgroundTypeWallpaper", @{
		@"is_blurred" : @(blurred),
		@"is_moving" : @(moving)});
}

static TDBackground *TGWallpaperRowTextBackground(NSDictionary *type, BOOL isDefault) {
	return [TDBackground objectWithJSON:TDFixtureJSON(@"background", @{
		@"id" : @1,
		@"name" : @"",
		@"is_dark" : @NO,
		@"is_default" : @(isDefault),
		@"type" : type,
	})];
}

TGTestOutcome TGWallpaperRowTextTestColourWordForSolidAndGradient(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGWallpaperColourWord(TGWallpaperRowTextBackground(TGWallpaperRowTextFillType(TGWallpaperRowTextSolid(0xFF0000)), NO))
			isEqualToString:@"#FF0000"],
		"one colour reads as a single hex value, upper case, six digits");
	TGTestExpectTrue(&outcome,
		[TGWallpaperColourWord(TGWallpaperRowTextBackground(TGWallpaperRowTextFillType(TGWallpaperRowTextGradient(0x0000FF, 0x0000FF)), NO))
			isEqualToString:@"#0000FF"],
		"a gradient whose ends are equal is a solid colour, not a range");
	TGTestExpectTrue(&outcome,
		[TGWallpaperColourWord(TGWallpaperRowTextBackground(TGWallpaperRowTextFillType(TGWallpaperRowTextGradient(0x000000, 0xFFFFFF)), NO))
			isEqualToString:@"#000000 to #FFFFFF"],
		"two different ends read as a range");
	TGTestExpectTrue(&outcome,
		TGWallpaperColourWord(TGWallpaperRowTextBackground(TGWallpaperRowTextPhotoType(NO, NO), NO)) == nil,
		"a photo has no colour word, so the detail line omits it entirely");

	return outcome;
}

TGTestOutcome TGWallpaperRowTextTestColourWordIgnoresTheAlphaByte(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGWallpaperColourWord(TGWallpaperRowTextBackground(TGWallpaperRowTextFillType(TGWallpaperRowTextSolid(0xFF112233)), NO))
			isEqualToString:@"#112233"],
		"a colour arriving with a high byte set must print six digits, not eight");
	TGTestExpectTrue(&outcome,
		[TGWallpaperColourWord(TGWallpaperRowTextBackground(TGWallpaperRowTextFillType(TGWallpaperRowTextGradient(0xFF112233, 0x00112233)), NO))
			isEqualToString:@"#112233"],
		"two colours that differ only in the ignored high byte are the same colour, so the row must not "
		"claim a gradient");

	return outcome;
}

TGTestOutcome TGWallpaperRowTextTestTitleNamesGradientOnlyWhenTheEndsDiffer(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *gradient = TGWallpaperTitleForBackground(
		TGWallpaperRowTextBackground(TGWallpaperRowTextFillType(TGWallpaperRowTextGradient(0x000000, 0xFFFFFF)), NO), 0);
	NSString *solid = TGWallpaperTitleForBackground(
		TGWallpaperRowTextBackground(TGWallpaperRowTextFillType(TGWallpaperRowTextSolid(0x123456)), NO), 0);
	NSString *equalEnds = TGWallpaperTitleForBackground(
		TGWallpaperRowTextBackground(TGWallpaperRowTextFillType(TGWallpaperRowTextGradient(0x123456, 0x123456)), NO), 0);
	NSString *theme = TGWallpaperTitleForBackground(
		TGWallpaperRowTextBackground(TDFixtureJSON(@"backgroundTypeChatTheme", @{ @"theme_name" : @"night"}), NO), 3);

	TGTestExpectTrue(&outcome, [gradient isEqualToString:@"Gradient"],
			"a fill with two different ends is titled Gradient");
	TGTestExpectTrue(&outcome, [solid isEqualToString:@"Solid colour"],
		"a solid fill is a solid colour");
	TGTestExpectTrue(&outcome, [equalEnds isEqualToString:@"Solid colour"],
		"a gradient whose ends match is a solid colour, not a range");
	TGTestExpectTrue(&outcome, [theme isEqualToString:@"Chat theme"],
		"a theme background is named, not numbered");

	return outcome;
}

TGTestOutcome TGWallpaperRowTextTestTitleNumbersPatternsAndPhotographsFromOne(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDBackground *pattern = TGWallpaperRowTextBackground(TGWallpaperRowTextPatternType(TGWallpaperRowTextSolid(0), NO), NO);
	TGTestExpectTrue(&outcome, [TGWallpaperTitleForBackground(pattern, 0) isEqualToString:@"Pattern 1"],
		"the first pattern reads as 1, not 0: the index is a row position, the title is what the user counts");
	TGTestExpectTrue(&outcome, [TGWallpaperTitleForBackground(pattern, 4) isEqualToString:@"Pattern 5"],
		"and the fifth reads as 5");
	TGTestExpectTrue(&outcome,
		[TGWallpaperTitleForBackground(TGWallpaperRowTextBackground(TGWallpaperRowTextPhotoType(NO, NO), NO), 0)
			isEqualToString:@"Photograph 1"],
		"a photo is numbered the same way, from one");

	return outcome;
}

TGTestOutcome TGWallpaperRowTextTestDetailJoinsOnlyThePartsThatApply(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
		[TGWallpaperDetailForBackground(TGWallpaperRowTextBackground(TGWallpaperRowTextPhotoType(NO, NO), NO))
			isEqualToString:@"photo"],
		"a plain photo wallpaper says so");
	TGTestExpectTrue(&outcome,
		[TGWallpaperDetailForBackground(TGWallpaperRowTextBackground(TGWallpaperRowTextFillType(TGWallpaperRowTextSolid(0x112233)), NO))
			isEqualToString:@"#112233"],
		"a fill is not a photo, so the detail line carries only its colour");
	TGTestExpectTrue(&outcome,
		[TGWallpaperDetailForBackground(TGWallpaperRowTextBackground(TGWallpaperRowTextPhotoType(YES, YES), YES))
			isEqualToString:@"photo, blurred, moving, built in"],
		"every applicable part appears once, in this order, joined with a comma and a space");
	TGTestExpectTrue(&outcome,
		[TGWallpaperDetailForBackground(TGWallpaperRowTextBackground(TGWallpaperRowTextPatternType(TGWallpaperRowTextSolid(0x112233), YES), NO))
			isEqualToString:@"#112233, moving"],
		"a pattern is not a photo, and its colour and motion are the parts that apply");
	TGTestExpectTrue(&outcome,
		[TGWallpaperDetailForBackground(TGWallpaperRowTextBackground(TDFixtureJSON(@"backgroundTypeChatTheme", @{ @"theme_name" : @"night"}), NO))
			isEqualToString:@""],
		"a background with nothing to say about it gets an empty detail line rather than a stray comma");

	return outcome;
}
