#import "tg_emoji_substitution_tests.h"
#import "../../src/Utilities/TGEmojiSubstitution.h"

static TGEmojiGlyphs *TGEmojiSubstitutionTestGlyphs(BOOL fontAvailable, BOOL draws, NSString *imageKey) {
	return [TGEmojiGlyphs glyphsWithFontAvailable:fontAvailable
		draws:^BOOL(const UTF32Char *scalars, NSInteger count) {
			return draws;
		}
		hasImage:^BOOL(NSString *key) {
			return imageKey && [key isEqualToString:imageKey];
		}];
}

static NSAttributedString *TGEmojiSubstitutionTestSource(NSString *text) {
	return [[NSAttributedString alloc] initWithString:text];
}

TGTestOutcome TGEmojiSubstitutionTestWithoutFontOrImageTextIsUntouched(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGEmojiGlyphs *glyphs = TGEmojiSubstitutionTestGlyphs(NO, NO, nil);
	NSAttributedString *swapped = TGEmojiSubstituteInString(TGEmojiSubstitutionTestSource(@"\U0001F642 telegram.org"), glyphs);

	TGTestExpectTrue(&outcome, swapped == nil,
			"with no emoji font and no image for the key the emoji must stay as typed, so substitution reports no change");

	return outcome;
}

TGTestOutcome TGEmojiSubstitutionTestImageReplacesEmojiWhenTheFontIsMissing(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGEmojiGlyphs *glyphs = TGEmojiSubstitutionTestGlyphs(NO, NO, @"1f642");
	NSAttributedString *swapped = TGEmojiSubstituteInString(TGEmojiSubstitutionTestSource(@"a\U0001F642b"), glyphs);

	TGTestExpectTrue(&outcome, swapped != nil,
			"an emoji with an image in the bundle and no system glyph must be replaced, which reports a change");
	TGTestExpectTrue(&outcome, [swapped.string rangeOfString:@"\U0001F642"].location == NSNotFound,
			"the replaced text must no longer carry the original emoji character");

	return outcome;
}

TGTestOutcome TGEmojiSubstitutionTestDrawnGlyphIsNotReplaced(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGEmojiGlyphs *glyphs = TGEmojiSubstitutionTestGlyphs(YES, YES, @"1f642");
	NSAttributedString *swapped = TGEmojiSubstituteInString(TGEmojiSubstitutionTestSource(@"\U0001F642"), glyphs);

	TGTestExpectTrue(&outcome, swapped == nil,
			"an emoji the system font draws must be left alone even when an image exists for it");

	return outcome;
}
