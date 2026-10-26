#import "tg_strings_tests.h"
#import "TGStrings.h"
#import "TGLocalization.h"
#import "TGPluralRules.h"

static NSDictionary *TGStringsBundleTable(NSString *language) {
	NSString *directory = [[NSBundle mainBundle] pathForResource:language ofType:@"lproj"];
	return [NSDictionary dictionaryWithContentsOfFile:[directory stringByAppendingPathComponent:@"Localizable.strings"]];
}

static void TGStringsResetPack(void) {
	[[TGLocalization shared] clearInstalledPack];
}

TGTestOutcome TGStringsTestEnglishTableResolvesEveryKey(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGStringsResetPack();
	NSDictionary *english = TGStringsBundleTable(@"en");
	TGTestExpectTrue(&outcome, english.count > 0, "the English table must be bundled next to the test binary");

	NSUInteger wrong = 0;
	for (NSString *key in english) {
		if (![TGLocalizedString(key) isEqualToString:english[key]])
			wrong++;
	}
	TGTestExpectTrue(&outcome, wrong == 0,
			"every key of the English table must resolve to its English text with no pack installed");

	return outcome;
}

TGTestOutcome TGStringsTestBundleTextWhenPackLacksKey(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *german = TGStringsBundleTable(@"de")[@"Common.Done"];
	[[TGLocalization shared] installPackId:@"de" strings:@{@"Chat.Title": @"Chats"}];
	TGTestExpectTrue(&outcome, [TGStr_Common_Done() isEqualToString:german],
			"a pack that lacks the key leaves the bundled text of the language in place");
	TGStringsResetPack();

	return outcome;
}

TGTestOutcome TGStringsTestPackTextWhenPresent(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	[[TGLocalization shared] installPackId:@"de" strings:@{@"Common.Done": @"Fertig"}];
	TGTestExpectTrue(&outcome, [TGStr_Common_Done() isEqualToString:@"Fertig"],
			"a pack that carries the key replaces the bundled text");
	TGStringsResetPack();

	return outcome;
}

TGTestOutcome TGStringsTestPluralAccessorUsesEnglishForms(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGStringsResetPack();
	TGTestExpectTrue(&outcome, [TGStr_MessageTimer_Days(1) isEqualToString:@"1 day"],
			"a count of one takes the English one form");
	TGTestExpectTrue(&outcome, [TGStr_MessageTimer_Days(5) isEqualToString:@"5 days"],
			"a count of five takes the English other form and substitutes the count");

	return outcome;
}

TGTestOutcome TGStringsTestPluralPackFormsReplaceBundle(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	[[TGLocalization shared] installPackId:@"de" strings:@{@"MessageTimer.Days": @{@"one": @"%d Tag!", @"other": @"%d Tage!"}}];
	TGTestExpectTrue(&outcome, [TGStr_MessageTimer_Days(5) isEqualToString:@"5 Tage!"],
			"a complete pack plural family replaces the bundled forms and substitutes the count");
	TGTestExpectTrue(&outcome, [TGStr_MessageTimer_Days(1) isEqualToString:@"1 Tag!"],
			"the pack's one form is used for a count of one");
	TGStringsResetPack();

	return outcome;
}

TGTestOutcome TGStringsTestIncompletePackPluralIsNotInstalled(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *bundled = TGStringsBundleTable(@"de")[@"MessageTimer.Days_any"];
	[[TGLocalization shared] installPackId:@"de" strings:@{@"MessageTimer.Days": @{@"other": @"%d Tage"}}];
	TGTestExpectTrue(&outcome, [TGStr_MessageTimer_Days(5) isEqualToString:TGPluralSubstituteCount(bundled, 5)],
			"a pack plural family without the forms of its language leaves the bundled forms in place");
	TGStringsResetPack();

	return outcome;
}

TGTestOutcome TGStringsTestFormatAccessorFormatsArguments(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGStringsResetPack();
	TGTestExpectTrue(&outcome,
			[TGStr_ChannelMessages_PriceSectionFooterValue(@"5") isEqualToString:@"You will receive 5% of the selected fee for each incoming message."],
			"a format accessor fills its argument into the English format and keeps the literal percent sign");

	return outcome;
}

TGTestOutcome TGStringsTestPercentOnlyAccessorRendersPercent(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGStringsResetPack();
	TGTestExpectTrue(&outcome, [TGStr_Stories_Uploading0() isEqualToString:@"Uploading 0%"],
			"a percent-only format accessor writes a single percent sign for %%");

	return outcome;
}

TGTestOutcome TGStringsTestRawFormatAccessorReturnsFormat(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGStringsResetPack();
	NSString *english = TGStringsBundleTable(@"en")[@"ChannelMessages.PriceSectionFooterValue"];
	TGTestExpectTrue(&outcome, [TGStrFormat_ChannelMessages_PriceSectionFooterValue() isEqualToString:english],
			"the raw format accessor returns the English format text unformatted");

	return outcome;
}

TGTestOutcome TGStringsTestPackFormatWithSameSpecifiersIsInstalled(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	[[TGLocalization shared] installPackId:@"de" strings:@{@"ChannelMessages.PriceSectionFooterValue": @"Sie erhalten %1$@%% der Gebuehr."}];
	TGTestExpectTrue(&outcome,
			[TGStrFormat_ChannelMessages_PriceSectionFooterValue() isEqualToString:@"Sie erhalten %1$@%% der Gebuehr."],
			"a pack format with the same specifiers as the bundled text replaces it");
	TGStringsResetPack();

	return outcome;
}

TGTestOutcome TGStringsTestPackFormatWithForeignSpecifiersIsRefused(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *bundled = TGStringsBundleTable(@"de")[@"ChannelMessages.PriceSectionFooterValue"];
	[[TGLocalization shared] installPackId:@"de" strings:@{@"ChannelMessages.PriceSectionFooterValue": @"Sie erhalten %1$@%% %s der Gebuehr."}];
	TGTestExpectTrue(&outcome, [TGStrFormat_ChannelMessages_PriceSectionFooterValue() isEqualToString:bundled],
			"a pack format with a conversion the bundled text does not have is not installed");
	[[TGLocalization shared] installPackId:@"de" strings:@{@"ChannelMessages.PriceSectionFooterValue": @"Sie erhalten %1$@%%%n der Gebuehr."}];
	TGTestExpectTrue(&outcome, [TGStrFormat_ChannelMessages_PriceSectionFooterValue() isEqualToString:bundled],
			"a pack format with %n is not installed");
	[[TGLocalization shared] installPackId:@"de" strings:@{@"ChannelMessages.PriceSectionFooterValue": @"Sie erhalten %1$d%% der Gebuehr."}];
	TGTestExpectTrue(&outcome, [TGStrFormat_ChannelMessages_PriceSectionFooterValue() isEqualToString:bundled],
			"a pack format that gives its argument another type is not installed");
	[[TGLocalization shared] installPackId:@"de" strings:@{@"ChannelMessages.PriceSectionFooterValue": @"Sie erhalten %1$@%% der %@ Gebuehr."}];
	TGTestExpectTrue(&outcome, [TGStrFormat_ChannelMessages_PriceSectionFooterValue() isEqualToString:bundled],
			"a pack format with an extra argument is not installed");
	TGStringsResetPack();

	return outcome;
}

TGTestOutcome TGStringsTestPackPluralFormThatIsNotCountOnlyIsRefused(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *bundled = TGStringsBundleTable(@"de")[@"MessageTimer.Days_any"];
	[[TGLocalization shared] installPackId:@"de" strings:@{@"MessageTimer.Days": @{@"one": @"%d Tag!", @"other": @"%d Tage %s!"}}];
	TGTestExpectTrue(&outcome, [TGStr_MessageTimer_Days(5) isEqualToString:TGPluralSubstituteCount(bundled, 5)],
			"a pack plural family with a form that is not count-only is not installed");
	TGStringsResetPack();

	return outcome;
}
