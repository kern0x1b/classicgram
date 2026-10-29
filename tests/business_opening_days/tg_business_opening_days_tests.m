#import "tg_business_opening_days_tests.h"
#import "TDBusinessOpeningHours.h"
#import "TDBusinessOpeningHoursInterval.h"
#import "../../src/Utilities/TGBusinessOpeningDay.h"

static TDBusinessOpeningHours *TGBusinessOpeningDaysTestHours(NSString *timeZoneId, NSArray<NSArray<NSNumber *> *> *ranges) {
	NSMutableArray<TDBusinessOpeningHoursInterval *> *intervals = [NSMutableArray array];
	for (NSArray<NSNumber *> *range in ranges)
		[intervals addObject:[[TDBusinessOpeningHoursInterval alloc] initWithStartMinute:range[0].intValue
																			   endMinute:range[1].intValue]];
	return [[TDBusinessOpeningHours alloc] initWithTimeZoneId:timeZoneId openingHours:intervals];
}

TGTestOutcome TGBusinessOpeningDaysTestReadsIntervalMinutesIntoTheirOwnDay(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDBusinessOpeningHours *hours = TGBusinessOpeningDaysTestHours(@"UTC", @[ @[ @(2 * 24 * 60 + 600), @(2 * 24 * 60 + 1080) ] ]);
	NSArray<TGBusinessOpeningDay *> *days = [TGBusinessOpeningDay weekFromOpeningHours:hours];
	TGBusinessOpeningDay *day = days[2];

	TGTestExpectEqualInteger(&outcome, days.count, 7,
		"a loaded week always has seven days");
	TGTestExpectTrue(&outcome, day.open,
		"an interval inside the third day must mark that day open");
	TGTestExpectEqualInteger(&outcome, day.startMinute, 600,
		"the day-relative start must subtract the day's own offset");
	TGTestExpectEqualInteger(&outcome, day.endMinute, 1080,
		"the day-relative end must subtract the day's own offset");
	TGTestExpectEqualInteger(&outcome, day.intervalCount, 1,
		"a single interval counts once for its day");
	TGTestExpectTrue(&outcome, !days[0].open,
		"days without an interval stay closed");

	return outcome;
}

TGTestOutcome TGBusinessOpeningDaysTestClampsMinuteZeroAndTheDayBoundary(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDBusinessOpeningHours *hours = TGBusinessOpeningDaysTestHours(@"UTC", @[
		@[ @0, @(9 * 60) ],
		@[ @(2 * 24 * 60 + 600), @(3 * 24 * 60) ],
	]);
	NSArray<TGBusinessOpeningDay *> *days = [TGBusinessOpeningDay weekFromOpeningHours:hours];

	TGTestExpectTrue(&outcome, days[0].open,
		"an interval starting exactly at minute 0 must mark its day open");
	TGTestExpectEqualInteger(&outcome, days[0].startMinute, 0,
		"an interval starting at minute 0 must keep startMinute at 0");
	TGTestExpectEqualInteger(&outcome, days[0].endMinute, 9 * 60,
		"an interval ending inside its day must keep its endMinute");
	TGTestExpectEqualInteger(&outcome, days[2].endMinute, 24 * 60,
		"an interval ending exactly at 24:00 must land on the boundary, not be clamped below it");

	return outcome;
}

TGTestOutcome TGBusinessOpeningDaysTestSpillsOverMidnightIntoTheNextDay(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDBusinessOpeningHours *hours = TGBusinessOpeningDaysTestHours(@"UTC", @[ @[ @(24 * 60 + 600), @(24 * 60 + 1500) ] ]);
	NSArray<TGBusinessOpeningDay *> *days = [TGBusinessOpeningDay weekFromOpeningHours:hours];

	TGTestExpectEqualInteger(&outcome, days[1].endMinute, 24 * 60,
		"an end that spills past its own day's midnight must stop that day's fragment at midnight");
	TGTestExpectTrue(&outcome, days[2].open,
		"a spillover must carry the remainder onto the next day instead of dropping it");
	TGTestExpectEqualInteger(&outcome, days[2].startMinute, 0,
		"the carried remainder starts at the next day's midnight");
	TGTestExpectEqualInteger(&outcome, days[2].endMinute, 60,
		"the carried remainder ends at the spilled minute of the next day");

	return outcome;
}

TGTestOutcome TGBusinessOpeningDaysTestOvernightWrapsFromSundayToMonday(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDBusinessOpeningHours *hours = TGBusinessOpeningDaysTestHours(@"UTC", @[ @[ @(6 * 24 * 60 + 1200), @(7 * 24 * 60 + 120) ] ]);
	NSArray<TGBusinessOpeningDay *> *days = [TGBusinessOpeningDay weekFromOpeningHours:hours];

	TGTestExpectEqualInteger(&outcome, days[6].endMinute, 24 * 60,
		"the Sunday fragment must stop at its own midnight");
	TGTestExpectTrue(&outcome, days[0].open,
		"the overnight remainder must wrap around onto Monday");
	TGTestExpectEqualInteger(&outcome, days[0].endMinute, 120,
		"Monday's fragment ends at the spilled minute");

	return outcome;
}

TGTestOutcome TGBusinessOpeningDaysTestNilHoursDefaultToClosedNineToSix(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray<TGBusinessOpeningDay *> *days = [TGBusinessOpeningDay weekFromOpeningHours:nil];

	TGTestExpectEqualInteger(&outcome, days.count, 7,
		"no hours still yields a full week");
	TGTestExpectTrue(&outcome, !days[3].open,
		"unlisted days default to closed");
	TGTestExpectEqualInteger(&outcome, days[3].startMinute, 9 * 60,
		"a closed day starts at nine o'clock by default");
	TGTestExpectEqualInteger(&outcome, days[3].endMinute, 18 * 60,
		"a closed day ends at six o'clock by default");
	TGTestExpectTrue(&outcome, [TGBusinessOpeningDay openingHoursFromWeek:days timeZoneId:@"UTC"] == nil,
		"a week with no open day builds no opening hours");

	return outcome;
}

TGTestOutcome TGBusinessOpeningDaysTestSplitIntervalsAreComplex(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDBusinessOpeningHours *split = TGBusinessOpeningDaysTestHours(@"UTC", @[ @[ @60, @120 ], @[ @300, @400 ] ]);
	NSArray<TGBusinessOpeningDay *> *splitDays = [TGBusinessOpeningDay weekFromOpeningHours:split];
	TGTestExpectEqualInteger(&outcome, splitDays[0].intervalCount, 2,
		"two intervals on one day must both count");
	TGTestExpectTrue(&outcome, [TGBusinessOpeningDay weekHasComplexSchedule:splitDays],
		"two intervals on one day make the schedule too complex to edit");

	TDBusinessOpeningHours *simple = TGBusinessOpeningDaysTestHours(@"UTC", @[ @[ @60, @120 ], @[ @(24 * 60 + 60), @(24 * 60 + 120) ] ]);
	NSArray<TGBusinessOpeningDay *> *simpleDays = [TGBusinessOpeningDay weekFromOpeningHours:simple];
	TGTestExpectTrue(&outcome, ![TGBusinessOpeningDay weekHasComplexSchedule:simpleDays],
		"one interval per day is an editable schedule");

	return outcome;
}

TGTestOutcome TGBusinessOpeningDaysTestRoundTripsThroughOpeningHours(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDBusinessOpeningHours *hours = TGBusinessOpeningDaysTestHours(@"Europe/London", @[
		@[ @(9 * 60), @(17 * 60) ],
		@[ @(24 * 60 + 600), @(24 * 60 + 660) ],
	]);
	NSArray<TGBusinessOpeningDay *> *days = [TGBusinessOpeningDay weekFromOpeningHours:hours];
	TDBusinessOpeningHours *back = [TGBusinessOpeningDay openingHoursFromWeek:days timeZoneId:@"Europe/London"];

	TGTestExpectEqualInteger(&outcome, back.openingHours.count, 2,
		"each open day writes one interval back");
	TGTestExpectEqualInteger(&outcome, back.openingHours[0].startMinute, 9 * 60,
		"Monday's start survives the round trip");
	TGTestExpectEqualInteger(&outcome, back.openingHours[0].endMinute, 17 * 60,
		"Monday's end survives the round trip");
	TGTestExpectEqualInteger(&outcome, back.openingHours[1].startMinute, 24 * 60 + 600,
		"Tuesday's start is offset by one whole day of minutes");
	TGTestExpectTrue(&outcome, [back.timeZoneId isEqualToString:@"Europe/London"],
		"the round trip keeps the time zone");

	return outcome;
}

TGTestOutcome TGBusinessOpeningDaysTestDropsIntervalsThatEndBeforeTheyStart(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDBusinessOpeningHours *hours = TGBusinessOpeningDaysTestHours(@"UTC", @[ @[ @600, @500 ] ]);
	NSArray<TGBusinessOpeningDay *> *days = [TGBusinessOpeningDay weekFromOpeningHours:hours];

	TGTestExpectTrue(&outcome, !days[0].open,
		"an interval that ends before it starts must not open its day");
	TGTestExpectTrue(&outcome, [TGBusinessOpeningDay openingHoursFromWeek:days timeZoneId:@"UTC"] == nil,
		"a week with only such an interval builds no opening hours");

	return outcome;
}
