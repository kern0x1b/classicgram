#import "tg_chat_overlay_layout_tests.h"

#import "../../src/Screens/Chat/Layout/TGChatOverlayLayout.h"

TGTestOutcome TGChatOverlayLayoutTestTheEmptyPlateCentresBelowThePinnedBanner(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	CGRect plate = TGChatEmptyPlateFrame(CGRectMake(0, 0, 320, 400), 40);
	CGFloat centreX = CGRectGetMidX(plate);
	CGFloat centreY = CGRectGetMidY(plate);

	TGTestExpectTrue(&outcome, centreX == 160,
			"the plate is centred across the history");
	TGTestExpectTrue(&outcome, CGRectGetMinY(plate) >= 40 && CGRectGetMaxY(plate) <= 400,
			"the plate never reaches under the pinned banner or past the bottom");
	TGTestExpectTrue(&outcome, centreY == 40 + (400 - 40) / 2,
			"the plate is centred in the space the pinned banner leaves");

	return outcome;
}

TGTestOutcome TGChatOverlayLayoutTestTheGlyphAndLabelCentreInsideThePlate(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	CGRect glyph = TGChatEmptyGlyphFrame(CGSizeMake(40, 40));
	CGRect label = TGChatEmptyLabelFrame(CGSizeMake(100, 20));

	TGTestExpectTrue(&outcome, CGRectGetMidX(glyph) == kChatEmptyPlateWidth / 2,
			"the glyph is centred across the plate");
	TGTestExpectTrue(&outcome, CGRectGetMidX(label) == kChatEmptyPlateWidth / 2,
			"the label is centred across the plate");
	TGTestExpectTrue(&outcome, CGRectGetMaxY(label) <= kChatEmptyPlateHeight,
			"the label stays inside the plate's bottom edge");
	TGTestExpectTrue(&outcome, CGRectGetMaxY(glyph) <= CGRectGetMinY(label),
			"the glyph sits above the label without overlapping it");

	return outcome;
}

TGTestOutcome TGChatOverlayLayoutTestTheFloatingButtonsStackWithAGap(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	CGFloat stackBottom = TGChatFloatingStackBottom(400, 40, 30);
	TGTestExpectTrue(&outcome, stackBottom == 323,
			"the stack rests above the input bar, the compose banner, the action bar and a gap");

	CGRect first = TGChatFloatingButtonFrame(320, stackBottom, 0);
	CGRect second = TGChatFloatingButtonFrame(320, stackBottom, 1);

	TGTestExpectTrue(&outcome, CGRectGetMinY(first) - CGRectGetMaxY(second) == kChatFloatingButtonGap,
			"the second button sits one gap above the first, with nothing overlapping");
	TGTestExpectTrue(&outcome, CGRectGetMaxX(first) == 320 - kChatFloatingButtonGap,
			"the buttons hug the right edge with the same gap");

	return outcome;
}

TGTestOutcome TGChatOverlayLayoutTestTheScrollBadgeCentresOnItsButton(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	CGRect narrow = TGChatScrollDownBadgeFrame(5);
	TGTestExpectTrue(&outcome, CGRectGetMidX(narrow) == kChatFloatingButtonSide / 2,
			"a short count is centred on the button it belongs to");
	TGTestExpectTrue(&outcome, narrow.size.width >= 18,
			"and it never shrinks below its round minimum");

	CGRect wide = TGChatScrollDownBadgeFrame(40);
	TGTestExpectTrue(&outcome, CGRectGetMidX(wide) == kChatFloatingButtonSide / 2,
			"a longer count stays centred on the button as it widens");
	TGTestExpectTrue(&outcome, wide.size.width > narrow.size.width,
			"and it grows with the text it shows");

	return outcome;
}
