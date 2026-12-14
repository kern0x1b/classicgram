#import "TGChatStackLayout.h"

static CGRect TGChatStackPlaceAbove(TGChatStackStrip strip, CGFloat *stackTop, CGFloat width) {
	CGRect frame = strip.frame;
	if (!strip.shown)
		return frame;
	frame.origin.y = *stackTop - frame.size.height;
	if (strip.fullWidth)
		frame.size.width = width;
	*stackTop = frame.origin.y;
	return frame;
}

TGChatStackFrames TGChatStackFramesMake(TGChatStackInputs inputs) {
	CGFloat width = inputs.bounds.width;
	CGFloat inputY = inputs.bounds.height - inputs.barHeight - inputs.keyboardHeight;

	TGChatStackFrames frames;
	frames.inputBar = CGRectMake(0, inputY, width, inputs.barHeight);
	frames.table = CGRectMake(0, 0, width, inputs.bounds.height - inputs.barHeight - inputs.keyboardHeight);

	CGFloat stackTop = inputY;
	frames.actionBar = TGChatStackPlaceAbove(inputs.actionBar, &stackTop, width);
	frames.composeBanner = TGChatStackPlaceAbove(inputs.composeBanner, &stackTop, width);
	frames.stickerSuggestions = TGChatStackPlaceAbove(inputs.stickerSuggestions, &stackTop, width);
	frames.mentionSuggestions = TGChatStackPlaceAbove(inputs.mentionSuggestions, &stackTop, width);
	frames.inlineQueryStrip = TGChatStackPlaceAbove(inputs.inlineQueryStrip, &stackTop, width);

	if (inputs.hasStickerPanel)
		frames.stickerPanel = inputs.stickerPanelOverKeyboard
			? CGRectMake(0, 0, width, inputs.bounds.height - inputs.keyboardHeight)
			: CGRectMake(0, inputY + inputs.barHeight, width, inputs.stickerDockHeight);
	else
		frames.stickerPanel = CGRectZero;

	CGFloat barTop = CGRectGetMaxY(frames.inputBar);
	frames.selectionPanel = inputs.selectionPanel;
	frames.selectionPanel.origin.y = barTop - inputs.selectionPanel.size.height;
	frames.recordPanel = inputs.recordPanel;
	frames.recordPanel.origin.y = barTop - inputs.recordPanel.size.height;
	return frames;
}
