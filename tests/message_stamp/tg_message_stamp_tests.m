#import "tg_message_stamp_tests.h"
#import "TDFixtures.h"
#import "TDLib.h"
#import "TGDateUtils.h"
#import "TGMessageStamp.h"

#import <Foundation/Foundation.h>

static TDMessage *TGMessageStampTestMessage(long long date, long long editDate) {
	NSMutableDictionary *json = [TDFixtureJSON(@"message", @{}) mutableCopy];
	json[@"date"] = @(date);
	json[@"edit_date"] = @(editDate);
	return [TDMessage objectWithJSON:json];
}

TGTestOutcome TGMessageStampTestCompactCountKeepsSmallCountsExact(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGMessageCompactCountText(0) isEqualToString:@"0"],
		"zero views reads as zero");
	TGTestExpectTrue(&outcome, [TGMessageCompactCountText(999) isEqualToString:@"999"],
		"a count under a thousand is shown exactly");
	return outcome;
}

TGTestOutcome TGMessageStampTestCompactCountRoundsThousandsAndMillions(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGMessageCompactCountText(1000) isEqualToString:@"1K"],
		"a whole thousand has no decimal part");
	TGTestExpectTrue(&outcome, [TGMessageCompactCountText(1500) isEqualToString:@"1.5K"],
		"a thousand and a half keeps one decimal");
	TGTestExpectTrue(&outcome, [TGMessageCompactCountText(999999) isEqualToString:@"999.9K"],
		"the thousands stop short of a million without rounding up to it");
	TGTestExpectTrue(&outcome, [TGMessageCompactCountText(1000000) isEqualToString:@"1M"],
		"a whole million has no decimal part");
	TGTestExpectTrue(&outcome, [TGMessageCompactCountText(2500000) isEqualToString:@"2.5M"],
		"two and a half million keeps one decimal");
	return outcome;
}

TGTestOutcome TGMessageStampTestStampIsTheSameWithinOneMinute(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDMessage *first = TGMessageStampTestMessage(1700000010, 0);
	TDMessage *second = TGMessageStampTestMessage(1700000030, 0);
	NSString *a = TGMessageStampText(first);
	NSString *b = TGMessageStampText(second);

	TGTestExpectTrue(&outcome, [a isEqualToString:b],
		"two messages sent in the same minute show the same time");
	TGTestExpectTrue(&outcome, [a isEqualToString:[TGDateUtils stringForShortTime:(int)1699999980]],
		"the time shown is the start of the minute the message was sent in");
	return outcome;
}

TGTestOutcome TGMessageStampTestEditedMessageWrapsTheTime(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *plain = TGMessageStampText(TGMessageStampTestMessage(1700000010, 0));
	NSString *edited = TGMessageStampText(TGMessageStampTestMessage(1700000010, 1700000500));

	TGTestExpectTrue(&outcome, ![edited isEqualToString:plain],
		"an edited message does not show the same stamp as an unedited one in the same minute");
	TGTestExpectTrue(&outcome, [edited rangeOfString:plain].location != NSNotFound,
		"the edited stamp still carries the time the message was sent");
	TGTestExpectTrue(&outcome, [TGMessageStampText(TGMessageStampTestMessage(1700000010, 0)) isEqualToString:plain],
		"an unedited message after an edited one still shows the plain stamp");
	return outcome;
}
