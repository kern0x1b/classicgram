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

TGTestOutcome TGChatOpenAnchorTestNothingReadAnchorsOnTheOldestMessage(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGTestExpectEqualLongLong(&outcome, TGChatUnreadAnchorMessageId(0), 1,
		"when nothing was read, the unread anchor is the oldest message, not the newest page");
	return outcome;
}

TGTestOutcome TGChatOpenAnchorTestReadMarkAnchorsOnItself(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;
	TGTestExpectEqualLongLong(&outcome, TGChatUnreadAnchorMessageId(4096), 4096,
		"when something was read, the unread anchor is the last read message");
	return outcome;
}
