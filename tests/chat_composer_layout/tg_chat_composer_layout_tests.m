#import "tg_chat_composer_layout_tests.h"

#import "../../src/Screens/Chat/Layout/TGChatComposerLayout.h"

TGTestOutcome TGChatComposerLayoutTestThePlaceholderStaysInsideTheInput(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGChatComposerTextFrames frames = TGChatComposerTextFramesMake(320, 36, 20, 0.5);

	TGTestExpectTrue(&outcome, CGRectGetMinX(frames.placeholder) >= CGRectGetMinX(frames.input) &&
			CGRectGetMaxX(frames.placeholder) <= CGRectGetMaxX(frames.input),
			"the placeholder never spills outside the text the field will take");
	TGTestExpectTrue(&outcome, CGRectGetMinX(frames.input) >= CGRectGetMinX(frames.plate) &&
			CGRectGetMaxX(frames.input) <= CGRectGetMaxX(frames.plate),
			"the text sits inside the grey plate");
	TGTestExpectTrue(&outcome, frames.placeholder.size.height == 20 && frames.input.size.height == 36,
			"the placeholder and the input keep the heights they were measured at");

	return outcome;
}

TGTestOutcome TGChatComposerLayoutTestTheBarSitsAtTheBottomWithItsShadowAbove(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGChatComposerBarInputs inputs = {.boundsHeight = 480, .barWidth = 320, .barHeight = 44, .shadowHeight = 4, .retinaPixel = 0.5};
	TGChatComposerBarFrames frames = TGChatComposerBarFramesMake(inputs);

	TGTestExpectTrue(&outcome, CGRectEqualToRect(frames.container, CGRectMake(0, 436, 320, 44)),
			"the bar is anchored to the bottom of the bounds");
	TGTestExpectTrue(&outcome, CGRectGetMaxY(frames.shadow) == CGRectGetMinY(frames.background),
			"the shadow lies directly above the bar's background");
	TGTestExpectTrue(&outcome, CGRectEqualToRect(frames.hairline, CGRectMake(0, 0, 320, 1)),
			"the hairline spans the full width along the top edge");

	return outcome;
}

TGTestOutcome TGChatComposerLayoutTestSendAndStickerButtonsStayClearOfEachOther(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGChatComposerBarInputs inputs = {.boundsHeight = 480, .barWidth = 320, .barHeight = 44, .shadowHeight = 4, .retinaPixel = 0.5};
	TGChatComposerBarFrames frames = TGChatComposerBarFramesMake(inputs);

	TGTestExpectTrue(&outcome, CGRectGetMaxX(frames.send) == 315,
			"the send button keeps a 5 point inset from the right edge");
	TGTestExpectTrue(&outcome, CGRectGetMaxX(frames.sticker) <= CGRectGetMinX(frames.send),
			"the sticker button sits left of the send button and never under it");
	TGTestExpectTrue(&outcome, CGRectGetMaxX(frames.attach) <= CGRectGetMinX(frames.sticker),
			"the attach button stays left of the sticker button");

	return outcome;
}
