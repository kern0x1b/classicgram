#import "tg_chat_open_anchor_tests.h"
#import "TGChatOpenAnchor.h"

TGTestOutcome TGChatOpenAnchorTestUnreadBeatsARememberedPosition(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGTestExpectEqualInteger(&outcome, TGChatOpenAnchorKindFor(NO, 3, YES), TGChatOpenAnchorUnread,
		"a chat with unread messages opens on the first unread even when a position was remembered");
	return outcome;
}

TGTestOutcome TGChatOpenAnchorTestUnreadWithoutARememberedPositionOpensOnUnread(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGTestExpectEqualInteger(&outcome, TGChatOpenAnchorKindFor(NO, 3, NO), TGChatOpenAnchorUnread,
		"a chat with unread messages and no remembered position opens on the first unread");
	return outcome;
}

TGTestOutcome TGChatOpenAnchorTestNothingUnreadOpensOnTheRememberedPosition(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGTestExpectEqualInteger(&outcome, TGChatOpenAnchorKindFor(NO, 0, YES), TGChatOpenAnchorRemembered,
		"a chat with nothing unread opens on its remembered position");
	return outcome;
}

TGTestOutcome TGChatOpenAnchorTestNothingUnreadNothingRememberedOpensAtTheBottom(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGTestExpectEqualInteger(&outcome, TGChatOpenAnchorKindFor(NO, 0, NO), TGChatOpenAnchorNone,
		"a chat with nothing unread and no remembered position has no anchor, so it opens at the bottom");
	return outcome;
}

TGTestOutcome TGChatOpenAnchorTestPinnedToAMessageHasNoAnchor(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGTestExpectEqualInteger(&outcome, TGChatOpenAnchorKindFor(YES, 3, YES), TGChatOpenAnchorNone,
		"a chat opened on a message or a topic keeps its own placement and takes no unread or remembered anchor");
	return outcome;
}

TGTestOutcome TGChatOpenAnchorTestNothingReadCountsTheOldestIncomingMessage(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGTestExpectEqualInteger(&outcome, TGChatMessageCountsAsUnread(NO, 1, 0, NO), YES,
		"when nothing was read, every incoming message counts as unread, the oldest one included");
	return outcome;
}

TGTestOutcome TGChatOpenAnchorTestOutgoingAndServiceMessagesNeverCount(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGTestExpectEqualInteger(&outcome, TGChatMessageCountsAsUnread(YES, 5, 0, NO), NO,
		"an outgoing or service message never counts as unread");
	return outcome;
}

TGTestOutcome TGChatOpenAnchorTestMessagesAtOrBelowTheReadMarkDoNotCount(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGTestExpectEqualInteger(&outcome, TGChatMessageCountsAsUnread(NO, 4096, 4096, NO), NO,
		"the last read message itself is not unread");
	TGTestExpectEqualInteger(&outcome, TGChatMessageCountsAsUnread(NO, 4095, 4096, NO), NO,
		"a message older than the read mark is not unread");
	TGTestExpectEqualInteger(&outcome, TGChatMessageCountsAsUnread(NO, 4097, 4096, NO), YES,
		"a message newer than the read mark is unread");
	return outcome;
}

TGTestOutcome TGChatOpenAnchorTestMessageReadThisSessionDoesNotCount(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGTestExpectEqualInteger(&outcome, TGChatMessageCountsAsUnread(NO, 5, 0, YES), NO,
		"a message that was shown and read in this session no longer counts as unread");
	return outcome;
}

TGTestOutcome TGChatOpenAnchorTestNothingReadDividerNeedsTheWholeUnreadRunLoaded(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGTestExpectEqualInteger(&outcome, TGChatUnreadStartIsLoaded(0, 3, 2), NO,
		"with nothing read, a window that holds fewer unread messages than the chat has does not hold the first unread");
	TGTestExpectEqualInteger(&outcome, TGChatUnreadStartIsLoaded(0, 3, 3), YES,
		"with nothing read, a window that holds every unread message holds the first unread");
	return outcome;
}

TGTestOutcome TGChatOpenAnchorTestReadMarkDividerIsAlwaysLoaded(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGTestExpectEqualInteger(&outcome, TGChatUnreadStartIsLoaded(4096, 3, 0), YES,
		"when something was read, the window is fetched around the read mark, so the first unread is loaded");
	return outcome;
}
