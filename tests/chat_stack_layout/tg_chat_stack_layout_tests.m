#import "tg_chat_stack_layout_tests.h"

#import "../../src/Screens/Chat/Layout/TGChatStackLayout.h"

static TGChatStackInputs TGChatStackLayoutTestInputs(void) {
	TGChatStackInputs inputs;
	inputs.bounds = CGSizeMake(320, 480);
	inputs.keyboardHeight = 216;
	inputs.barHeight = 44;
	inputs.hasStickerPanel = NO;
	inputs.stickerDockHeight = 0;
	inputs.stickerPanelOverKeyboard = NO;
	inputs.actionBar = (TGChatStackStrip){.shown = NO, .fullWidth = NO, .frame = CGRectZero};
	inputs.composeBanner = (TGChatStackStrip){.shown = NO, .fullWidth = NO, .frame = CGRectZero};
	inputs.stickerSuggestions = (TGChatStackStrip){.shown = NO, .fullWidth = NO, .frame = CGRectZero};
	inputs.mentionSuggestions = (TGChatStackStrip){.shown = NO, .fullWidth = NO, .frame = CGRectZero};
	inputs.inlineQueryStrip = (TGChatStackStrip){.shown = NO, .fullWidth = NO, .frame = CGRectZero};
	inputs.selectionPanel = CGRectZero;
	inputs.recordPanel = CGRectZero;
	return inputs;
}

TGTestOutcome TGChatStackLayoutTestInputBarSitsOnTheKeyboardAndTheTableFillsTheRest(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGChatStackFrames frames = TGChatStackFramesMake(TGChatStackLayoutTestInputs());

	TGTestExpectTrue(&outcome, CGRectEqualToRect(frames.inputBar, CGRectMake(0, 220, 320, 44)),
			"the input bar rests on top of the keyboard");
	TGTestExpectTrue(&outcome, CGRectEqualToRect(frames.table, CGRectMake(0, 0, 320, 220)),
			"the table fills everything above the input bar");

	return outcome;
}

TGTestOutcome TGChatStackLayoutTestShownStripsStackAboveTheBarAndHiddenOnesTakeNoRoom(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGChatStackInputs inputs = TGChatStackLayoutTestInputs();
	inputs.actionBar = (TGChatStackStrip){.shown = YES, .fullWidth = NO, .frame = CGRectMake(0, 0, 320, 30)};
	inputs.composeBanner = (TGChatStackStrip){.shown = YES, .fullWidth = NO, .frame = CGRectMake(0, 0, 320, 40)};
	inputs.mentionSuggestions = (TGChatStackStrip){.shown = NO, .fullWidth = NO, .frame = CGRectMake(0, 99, 320, 50)};
	TGChatStackFrames frames = TGChatStackFramesMake(inputs);

	TGTestExpectTrue(&outcome, frames.actionBar.origin.y == 190,
			"the action bar stands directly above the input bar");
	TGTestExpectTrue(&outcome, frames.composeBanner.origin.y == 150,
			"the compose banner stacks above the action bar, not over the input bar");
	TGTestExpectTrue(&outcome, CGRectEqualToRect(frames.mentionSuggestions, CGRectMake(0, 99, 320, 50)),
			"a hidden strip keeps its frame and does not push the others");

	return outcome;
}

TGTestOutcome TGChatStackLayoutTestAFullWidthStripStretchesKeepingItsX(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGChatStackInputs inputs = TGChatStackLayoutTestInputs();
	inputs.composeBanner = (TGChatStackStrip){.shown = YES, .fullWidth = YES, .frame = CGRectMake(10, 0, 100, 40)};
	TGChatStackFrames frames = TGChatStackFramesMake(inputs);

	TGTestExpectTrue(&outcome, CGRectEqualToRect(frames.composeBanner, CGRectMake(10, 180, 320, 40)),
			"a full-width strip takes the screen width and keeps its own x and height");

	return outcome;
}

TGTestOutcome TGChatStackLayoutTestTheStickerPanelSitsOverTheKeyboardOrInTheDock(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGChatStackInputs inputs = TGChatStackLayoutTestInputs();
	inputs.hasStickerPanel = YES;
	inputs.stickerPanelOverKeyboard = YES;
	TGChatStackFrames overKeyboard = TGChatStackFramesMake(inputs);
	TGTestExpectTrue(&outcome, CGRectEqualToRect(overKeyboard.stickerPanel, CGRectMake(0, 0, 320, 264)),
			"a sticker panel over the keyboard covers everything above the keyboard");

	inputs.stickerPanelOverKeyboard = NO;
	inputs.stickerDockHeight = 60;
	TGChatStackFrames docked = TGChatStackFramesMake(inputs);
	TGTestExpectTrue(&outcome, CGRectEqualToRect(docked.stickerPanel, CGRectMake(0, 264, 320, 60)),
			"a docked sticker panel sits directly under the input bar");

	inputs.hasStickerPanel = NO;
	TGChatStackFrames none = TGChatStackFramesMake(inputs);
	TGTestExpectTrue(&outcome, CGRectEqualToRect(none.stickerPanel, CGRectZero),
			"without a sticker panel there is no frame for one");

	return outcome;
}

TGTestOutcome TGChatStackLayoutTestSelectionAndRecordPanelsSitOnTheBarTop(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGChatStackInputs inputs = TGChatStackLayoutTestInputs();
	inputs.selectionPanel = CGRectMake(0, 0, 320, 50);
	inputs.recordPanel = CGRectMake(0, 0, 320, 60);
	TGChatStackFrames frames = TGChatStackFramesMake(inputs);

	TGTestExpectTrue(&outcome, CGRectEqualToRect(frames.selectionPanel, CGRectMake(0, 214, 320, 50)),
			"the selection panel's bottom edge meets the top of the input bar");
	TGTestExpectTrue(&outcome, CGRectEqualToRect(frames.recordPanel, CGRectMake(0, 204, 320, 60)),
			"the record panel's bottom edge meets the top of the input bar");

	return outcome;
}
