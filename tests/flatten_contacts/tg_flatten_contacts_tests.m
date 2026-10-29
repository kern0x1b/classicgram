#import "tg_flatten_contacts_tests.h"
#import "../../src/Wire/Flatten/TGFlattenContacts.h"
#import "TDBirthdate.h"
#import <Foundation/Foundation.h>

TGTestOutcome TGFlattenContactsTestBirthdateWithDayMonthAndYear(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDBirthdate *birthdate = [[TDBirthdate alloc] initWithDay:14 month:7 year:1990];

	TGTestExpectTrue(&outcome, [TGBirthdateText(birthdate) isEqualToString:@"14 July 1990"],
		"a birthdate with a year must render as \"<day> <month name> <year>\"");

	return outcome;
}

TGTestOutcome TGFlattenContactsTestBirthdateWithDayAndMonthOnly(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDBirthdate *birthdate = [[TDBirthdate alloc] initWithDay:1 month:1 year:0];

	TGTestExpectTrue(&outcome, [TGBirthdateText(birthdate) isEqualToString:@"1 January"],
		"a birthdate with no year must render as \"<day> <month name>\", with no year suffix");

	return outcome;
}

TGTestOutcome TGFlattenContactsTestBirthdateRejectsInvalidDay(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGBirthdateText([[TDBirthdate alloc] initWithDay:0 month:5 year:0]) == nil,
		"a day of 0 must compose to nil, not a fabricated date");
	TGTestExpectTrue(&outcome, TGBirthdateText([[TDBirthdate alloc] initWithDay:-3 month:5 year:0]) == nil,
		"a negative day must compose to nil, not crash");

	return outcome;
}

TGTestOutcome TGFlattenContactsTestBirthdateRejectsInvalidMonth(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGBirthdateText([[TDBirthdate alloc] initWithDay:10 month:0 year:0]) == nil,
		"a month of 0 must compose to nil, not a fabricated date");
	TGTestExpectTrue(&outcome, TGBirthdateText([[TDBirthdate alloc] initWithDay:10 month:13 year:0]) == nil,
		"a month of 13 must compose to nil, not index past the month name table");
	TGTestExpectTrue(&outcome, TGBirthdateText([[TDBirthdate alloc] initWithDay:31 month:12 year:2000]) != nil,
		"day 31 / month 12 is the last valid calendar month and must compose successfully");

	return outcome;
}

TGTestOutcome TGFlattenContactsTestBirthdateRejectsNilInput(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGBirthdateText(nil) == nil,
		"a nil birthdate must compose to nil, not crash");

	return outcome;
}

TGTestOutcome TGFlattenContactsTestBirthdateIsTodayMatchesTodaysDayAndMonth(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDateComponents *today = [[NSCalendar currentCalendar]
		components:(NSDayCalendarUnit | NSMonthCalendarUnit)
		  fromDate:[NSDate date]];
	TDBirthdate *birthdate = [[TDBirthdate alloc] initWithDay:(int32_t)today.day month:(int32_t)today.month year:0];

	TGTestExpectTrue(&outcome, TGBirthdateIsToday(birthdate),
			"a birthdate whose day and month match today's date must report YES");

	return outcome;
}

TGTestOutcome TGFlattenContactsTestBirthdateIsTodayRejectsADifferentMonth(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDateComponents *today = [[NSCalendar currentCalendar]
		components:(NSDayCalendarUnit | NSMonthCalendarUnit)
		  fromDate:[NSDate date]];
	NSInteger otherMonth = (today.month % 12) + 1;
	TDBirthdate *birthdate = [[TDBirthdate alloc] initWithDay:(int32_t)today.day month:(int32_t)otherMonth year:0];

	TGTestExpectTrue(&outcome, TGBirthdateIsToday(birthdate) == NO,
			"a birthdate whose month does not match today's month must report NO, even with a matching day");

	return outcome;
}

TGTestOutcome TGFlattenContactsTestBirthdateIsTodayRejectsInvalidDayOrMonth(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGBirthdateIsToday([[TDBirthdate alloc] initWithDay:0 month:5 year:0]) == NO,
		"a day of 0 must report NO, not crash");
	TGTestExpectTrue(&outcome, TGBirthdateIsToday([[TDBirthdate alloc] initWithDay:10 month:0 year:0]) == NO,
		"a month of 0 must report NO, not crash");

	return outcome;
}

TGTestOutcome TGFlattenContactsTestBirthdateIsTodayRejectsNilInput(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGBirthdateIsToday(nil) == NO,
			"a nil birthdate must report NO, not crash");

	return outcome;
}
