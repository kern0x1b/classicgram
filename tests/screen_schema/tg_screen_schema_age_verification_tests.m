#import "tg_screen_schema_age_verification_tests.h"
#import <Foundation/Foundation.h>
#import "TGAgeVerificationScreen.h"
#import "TGTableRow.h"
#import "TGTableScreen.h"
#import "TGTableSection.h"

static NSString *const kTGScreenSchemaAgeVerificationBody = @"To view sensitive content, you must confirm you are at least 18 years old.";

@interface TGScreenSchemaStubAgeVerificationSource : NSObject <TGAgeVerificationScreenSource>
@property (nonatomic, assign) BOOL hasBot;
@property (nonatomic, assign) NSInteger minimumAge;
@property (nonatomic, assign) NSInteger verifyCount;
@end

@implementation TGScreenSchemaStubAgeVerificationSource

- (NSInteger)minAge {
	return self.minimumAge;
}

- (BOOL)hasBotUsername {
	return self.hasBot;
}

- (void)verifyPressed {
	self.verifyCount++;
}

@end

static TGScreenSchemaStubAgeVerificationSource *TGScreenSchemaAgeVerificationSource(BOOL hasBot) {
	TGScreenSchemaStubAgeVerificationSource *source = [[TGScreenSchemaStubAgeVerificationSource alloc] init];
	source.hasBot = hasBot;
	source.minimumAge = 18;
	return source;
}

TGTestOutcome TGScreenSchemaAgeVerificationTestShape(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGAgeVerificationScreenBuild(TGScreenSchemaAgeVerificationSource(YES));
	TGTestExpectTrue(&outcome, [screen.title isEqualToString:@"Age Verification"], "the age verification screen is titled Age Verification");
	TGTestExpectTrue(&outcome, screen.closesWithDone, "the age verification screen closes with Done");
	TGTestExpectTrue(&outcome, screen.fidelity.separator == TGTableSeparatorSystem
		&& screen.fidelity.alignment == TGTableAlignmentSystem
		&& screen.fidelity.linkHighlight == TGTableLinkHighlightSystem
		&& screen.fidelity.appear == TGTableAppearKeep,
		"the age verification screen keeps system separators, alignment and link highlight and does not reload on appear");
	TGTestExpectEqualInteger(&outcome, screen.sections.count, 1, "the age verification screen has one section");

	TGTableSection *section = screen.sections[0];
	TGTestExpectTrue(&outcome, [section.identifier isEqualToString:@"verify"] && section.header == nil,
		"the verify section has no header");
	TGTestExpectTrue(&outcome, [section.footer isEqualToString:kTGScreenSchemaAgeVerificationBody],
		"the verify section footer is the body text");
	TGTestExpectEqualInteger(&outcome, section.rows.count, 1, "a bot username shows the verify row");

	TGTableRow *verify = section.rows[0];
	TGTestExpectTrue(&outcome, verify.kind == TGTableRowKindAction && [verify.identifier isEqualToString:@"verify"]
		&& [verify.title isEqualToString:@"Verify My Age"],
		"the verify row is an action plate titled Verify My Age");

	return outcome;
}

TGTestOutcome TGScreenSchemaAgeVerificationTestMinimumAge(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScreenSchemaStubAgeVerificationSource *source = TGScreenSchemaAgeVerificationSource(YES);
	source.minimumAge = 21;
	TGTableScreen *screen = TGAgeVerificationScreenBuild(source);
	TGTableSection *section = screen.sections[0];
	TGTestExpectTrue(&outcome, [section.footer isEqualToString:@"To view sensitive content, you must confirm you are at least 21 years old."],
		"the footer states the minimum age the source gives, not a fixed one");

	return outcome;
}

TGTestOutcome TGScreenSchemaAgeVerificationTestHiddenWithoutBot(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTableScreen *screen = TGAgeVerificationScreenBuild(TGScreenSchemaAgeVerificationSource(NO));
	TGTestExpectEqualInteger(&outcome, screen.sections.count, 1, "the verify section stays without a bot username");
	TGTableSection *section = screen.sections[0];
	TGTestExpectEqualInteger(&outcome, section.rows.count, 0, "without a bot username there is no verify row");
	TGTestExpectTrue(&outcome, [section.footer isEqualToString:kTGScreenSchemaAgeVerificationBody],
		"the footer still explains the age requirement without a bot username");

	return outcome;
}

TGTestOutcome TGScreenSchemaAgeVerificationTestVerifyRouting(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGScreenSchemaStubAgeVerificationSource *source = TGScreenSchemaAgeVerificationSource(YES);
	TGTableScreen *screen = TGAgeVerificationScreenBuild(source);
	TGTableRow *verify = ((TGTableSection *)screen.sections[0]).rows[0];
	TGTestExpectTrue(&outcome, verify.action != nil, "the verify row carries an action");
	verify.action();
	TGTestExpectEqualInteger(&outcome, source.verifyCount, 1, "pressing the verify row asks the source to verify");
	verify.action();
	TGTestExpectEqualInteger(&outcome, source.verifyCount, 2, "each press of the verify row asks the source again");

	return outcome;
}
