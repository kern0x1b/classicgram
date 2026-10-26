#import "tg_screen_schema_format_tests.h"
#import <Foundation/Foundation.h>
#import "TGTableFormat.h"

TGTestOutcome TGScreenSchemaFormatTestDateMissing(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *missing = @"missing";
	TGTestExpectTrue(&outcome, [TGTableFormatDate(0, missing) isEqualToString:missing],
		"a date of zero is the missing text the schema gives");
	TGTestExpectTrue(&outcome, [TGTableFormatDate(-5, missing) isEqualToString:missing],
		"a negative date is the missing text the schema gives");
	return outcome;
}

TGTestOutcome TGScreenSchemaFormatTestDateShown(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *shown = TGTableFormatDate(1700000000, @"missing");
	TGTestExpectTrue(&outcome, shown.length > 0 && ![shown isEqualToString:@"missing"],
		"a set date is formatted, not replaced by the missing text");
	TGTestExpectTrue(&outcome, [shown isEqualToString:TGTableFormatDate(1700000000, @"other")],
		"a set date formats the same whatever missing text is given");
	return outcome;
}
