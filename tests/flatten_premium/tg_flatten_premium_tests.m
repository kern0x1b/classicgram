#import "tg_flatten_premium_tests.h"
#import "TDFixtures.h"
#import "TDLib.h"
#import "../../src/TDLibClient/TGPremiumDerivation.h"
#import <Foundation/Foundation.h>

static TDPremiumFeature *TGFlattenPremiumFeatureNamed(NSString *typeName) {
	return [TDPremiumFeature objectWithJSON:TDFixtureJSON(typeName, @{})];
}

static TDBusinessFeature *TGFlattenPremiumBusinessFeatureNamed(NSString *typeName) {
	return [TDBusinessFeature objectWithJSON:TDFixtureJSON(typeName, @{})];
}

static TDPremiumLimitType *TGFlattenPremiumLimitTypeNamed(NSString *typeName) {
	return [TDPremiumLimitType objectWithJSON:TDFixtureJSON(typeName, @{})];
}

TGTestOutcome TGFlattenPremiumTestFullTypeAddsPrefixToShortTag(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGPremiumFullType(@"increasedLimits", @"premiumFeature")
					isEqualToString:@"premiumFeatureIncreasedLimits"],
			"a short tag must gain the prefix with its own first letter capitalised");
	TGTestExpectTrue(&outcome,
			[TGPremiumFullType(@"premiumFeatureIncreasedLimits", @"premiumFeature")
					isEqualToString:@"premiumFeatureIncreasedLimits"],
			"a tag that already carries the prefix must be returned unchanged");
	TGTestExpectTrue(&outcome, TGPremiumFullType(@"", @"premiumFeature") == nil,
			"an empty tag must produce no full type, not a bare prefix");

	return outcome;
}

TGTestOutcome TGFlattenPremiumTestTagStripsPrefixFromFullType(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *tag = TGPremiumTag(@"premiumFeatureIncreasedLimits", @"premiumFeature");

	TGTestExpectTrue(&outcome, [tag isEqualToString:@"increasedLimits"],
			"a full TDLib type must have its prefix stripped and its first letter lowercased");
	TGTestExpectTrue(&outcome,
			[TGPremiumFullType(tag, @"premiumFeature")
					isEqualToString:@"premiumFeatureIncreasedLimits"],
			"tag-then-full-type must round-trip back to the exact original TDLib type name");
	TGTestExpectTrue(&outcome, [TGPremiumTag(@"otherType", @"premiumFeature")
					isEqualToString:@"otherType"],
			"a type that does not carry the prefix must be returned unchanged");

	return outcome;
}

TGTestOutcome TGFlattenPremiumTestFeatureSupportedForKnownUnsupportedFeature(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGPremiumFeatureSupported(TGFlattenPremiumFeatureNamed(@"premiumFeatureCustomEmoji")) == NO,
			"customEmoji is in the unsupported set and must report as not supported");

	return outcome;
}

TGTestOutcome TGFlattenPremiumTestFeatureSupportedForUnknownFeature(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGPremiumFeatureSupported(TGFlattenPremiumFeatureNamed(@"premiumFeatureIncreasedLimits")) == YES,
			"a feature absent from the unsupported set must report as supported");

	return outcome;
}

TGTestOutcome TGFlattenPremiumTestFeatureSubtitleLooksUpKnownAndNilFeatures(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGPremiumFeatureSubtitle(TGFlattenPremiumFeatureNamed(@"premiumFeatureIncreasedLimits"))
					isEqualToString:@"Double the limits on folders, pinned chats and more"],
			"a known feature must resolve to its table subtitle");
	TGTestExpectTrue(&outcome, [TGPremiumFeatureSubtitle(nil) isEqualToString:@""],
			"a missing feature must resolve to an empty subtitle, not crash");

	return outcome;
}

TGTestOutcome TGFlattenPremiumTestBusinessSubtitleLooksUpKnownAndNilFeatures(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGPremiumBusinessSubtitle(TGFlattenPremiumBusinessFeatureNamed(@"businessFeatureLocation"))
					isEqualToString:@"Show your address on your profile"],
			"a known business feature must resolve to its table subtitle");
	TGTestExpectTrue(&outcome, [TGPremiumBusinessSubtitle(nil) isEqualToString:@""],
			"a missing business feature must resolve to an empty subtitle, not crash");

	return outcome;
}

TGTestOutcome TGFlattenPremiumTestFeatureTitleIsLocalizedNotSplitFromSchema(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGPremiumFeatureTitle(TGFlattenPremiumFeatureNamed(@"premiumFeatureImprovedDownloadSpeed"))
					isEqualToString:@"Faster Download Speed"],
			"a feature row's title must come from the localization table, not from splitting the schema name: "
			"splitting would render this as \"Improved download speed\"");
	TGTestExpectTrue(&outcome,
			[TGPremiumFeatureTitle(TGFlattenPremiumFeatureNamed(@"premiumFeatureVoiceRecognition"))
					isEqualToString:@"Voice-to-Text Conversion"],
			"the title table must use the wording the modern client uses, not the raw schema name");

	return outcome;
}

TGTestOutcome TGFlattenPremiumTestBusinessAndLimitTitlesAreLocalized(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGPremiumBusinessTitle(TGFlattenPremiumBusinessFeatureNamed(@"businessFeatureOpeningHours"))
					isEqualToString:@"Opening Hours"],
			"a business feature row's title must come from its own table");
	TGTestExpectTrue(&outcome,
			[TGPremiumLimitTitle(TGFlattenPremiumLimitTypeNamed(@"premiumLimitTypePinnedChatCount"))
					isEqualToString:@"Pinned Chats"],
			"a doubled-limit row's title must come from its own table rather than reading \"Pinned chat count\"");

	return outcome;
}

TGTestOutcome TGFlattenPremiumTestNilTitlesAreEmpty(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGPremiumFeatureTitle(nil) isEqualToString:@""],
			"a missing feature must produce an empty title, not crash");
	TGTestExpectTrue(&outcome, [TGPremiumBusinessTitle(nil) isEqualToString:@""],
			"a missing business feature must produce an empty title, not crash");
	TGTestExpectTrue(&outcome, [TGPremiumLimitTitle(nil) isEqualToString:@""],
			"a missing limit must produce an empty title, not crash");

	return outcome;
}

TGTestOutcome TGFlattenPremiumTestSubtitlesCoverEveryUnsupportedFeature(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *typeNames = @[ @"premiumFeatureDisabledAds", @"premiumFeatureTextComposition", @"premiumFeatureRichMessages",
		@"premiumFeatureCustomEmoji", @"premiumFeatureAccentColor", @"premiumFeatureChecklists",
		@"premiumFeatureRealTimeChatTranslation" ];
	for (NSString *typeName in typeNames) {
		TGTestExpectTrue(&outcome, TGPremiumFeatureSubtitle(TGFlattenPremiumFeatureNamed(typeName)).length > 0,
				"an unsupported premium feature is still drawn (greyed) rather than hidden, so every feature in the "
				"unsupported set needs a subtitle: a missing one renders as a blank line");
	}

	return outcome;
}
