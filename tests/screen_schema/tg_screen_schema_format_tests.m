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

TGTestOutcome TGScreenSchemaFormatTestRelativeMissing(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *missing = @"missing";
	TGTestExpectTrue(&outcome, [TGTableFormatRelativeAt(0, 1700000000, missing) isEqualToString:missing],
		"a relative time of zero is the missing text the schema gives");
	TGTestExpectTrue(&outcome, [TGTableFormatRelativeAt(-5, 1700000000, missing) isEqualToString:missing],
		"a negative relative time is the missing text the schema gives");
	return outcome;
}

TGTestOutcome TGScreenSchemaFormatTestRelativeSpans(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	long long now = 1700000000;
	NSString *missing = @"missing";
	TGTestExpectTrue(&outcome, [TGTableFormatRelativeAt(now - 30, now, missing) isEqualToString:@"just now"],
		"a time less than a minute ago is just now");
	TGTestExpectTrue(&outcome, [TGTableFormatRelativeAt(now + 100, now, missing) isEqualToString:@"just now"],
		"a time after now, from clock skew, is just now");
	TGTestExpectTrue(&outcome, [TGTableFormatRelativeAt(now - 60, now, missing) isEqualToString:@"1 minute ago"],
		"a minute ago uses the singular minute wording");
	TGTestExpectTrue(&outcome, [TGTableFormatRelativeAt(now - 300, now, missing) isEqualToString:@"5 minutes ago"],
		"minutes under an hour count the whole minutes");
	TGTestExpectTrue(&outcome, [TGTableFormatRelativeAt(now - 3600, now, missing) isEqualToString:@"1 hour ago"],
		"an hour ago uses the singular hour wording");
	TGTestExpectTrue(&outcome, [TGTableFormatRelativeAt(now - 3 * 3600 - 1800, now, missing) isEqualToString:@"3 hours ago"],
		"hours under a day count the whole hours");
	TGTestExpectTrue(&outcome, [TGTableFormatRelativeAt(now - 86400, now, missing)
		isEqualToString:TGTableFormatDate(now - 86400, missing)],
		"a day or more ago is the absolute date");
	return outcome;
}

TGTestOutcome TGScreenSchemaFormatTestRelativeNow(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	long long now = (long long)[[NSDate date] timeIntervalSince1970];
	TGTestExpectTrue(&outcome, [TGTableFormatRelative(now - 5, @"missing") isEqualToString:@"just now"],
		"a relative time of a few seconds ago, at the current time, is just now");
	return outcome;
}
