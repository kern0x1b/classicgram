#import "tg_unread_summary_key_tests.h"
#import "../../src/TDLibClient/TGUnreadSummary.h"

TGTestOutcome TGUnreadSummaryKeyTestTheChipReadsWhatTheBadgeCounts(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGUnreadSummary *summary = [TGUnreadSummary summaryWithChats:3 unmutedChats:2 messages:11 unmutedMessages:7];

	TGTestExpectTrue(&outcome,
			[summary badgeCountCountingChats:NO includingMuted:NO] == 7,
			"the default - count messages, leave muted chats out - is what the folder chip shows");
	TGTestExpectTrue(&outcome,
			[summary badgeCountCountingChats:NO includingMuted:YES] == 11,
			"including muted chats counts their messages too");
	TGTestExpectTrue(&outcome,
			[summary badgeCountCountingChats:YES includingMuted:NO] == 2,
			"when the badge counts chats the chip counts chats, or the two numbers on one screen "
			"would mean different things");
	TGTestExpectTrue(&outcome,
			[summary badgeCountCountingChats:YES includingMuted:YES] == 3,
			"and with muted chats included it is every chat that has something unread");

	return outcome;
}
