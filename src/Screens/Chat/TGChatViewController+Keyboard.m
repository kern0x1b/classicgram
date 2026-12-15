#import "TGChatViewController.h"
#import "TGNotificationCatalog.h"
#import "TGChatViewControllerInternal.h"
#import "TGStickerPanelView.h"
#import "TGStickerSuggestionStrip.h"
#import "TGMentionSuggestionViewController.h"
#import "TGInlineQueryResultsViewController.h"
#import "TGChatStackLayout.h"

static TGChatStackStrip TGChatStackStripOf(UIView *view, BOOL fullWidth) {
	TGChatStackStrip strip;
	strip.shown = view && !view.hidden;
	strip.fullWidth = fullWidth;
	strip.frame = view ? view.frame : CGRectZero;
	return strip;
}

@implementation TGChatViewController (Keyboard)

- (void)adoptKeyboardDuration:(NSTimeInterval)duration curve:(int64_t)curve {
	self.keyboardDuration = duration;
	self.keyboardCurve = (UIViewAnimationCurve)curve;
}

- (void)keyboardWillShow:(TGKeyboardWillShowPayload *)payload {
	CGRect kb = payload.frame;
	CGRect viewBounds = self.view.bounds;
	[TGStickerPanelView noteSystemKeyboardHeight:MIN(kb.size.width, kb.size.height)
									   landscape:(viewBounds.size.width > viewBounds.size.height)];

	if (self.stickerPanel && !self.stickerPanelSearching) {
		[self.stickerPanel removeFromSuperview];
		self.stickerPanel = nil;
	}
	self.keyboardOnScreen = YES;
	[self adoptKeyboardDuration:payload.duration curve:payload.curve];
	[self shiftForKeyboardHeight:kb.size.height];
}

- (void)keyboardWillHide:(TGKeyboardWillHidePayload *)payload {
	self.keyboardOnScreen = NO;
	[self adoptKeyboardDuration:payload.duration curve:payload.curve];

	[self shiftForKeyboardHeight:[self stickerPanelDockHeight]];
}

- (void)keyboardWillChangeFrame:(TGKeyboardWillChangeFramePayload *)payload {
	if (!self.keyboardOnScreen)
		return;

	CGRect kb = payload.frame;
	CGRect viewBounds = self.view.bounds;
	[TGStickerPanelView noteSystemKeyboardHeight:MIN(kb.size.width, kb.size.height)
									   landscape:(viewBounds.size.width > viewBounds.size.height)];
	[self adoptKeyboardDuration:payload.duration curve:payload.curve];
	[self shiftForKeyboardHeight:kb.size.height];
}

- (CGFloat)stickerPanelDockHeight {
	if (!self.stickerPanel)
		return 0;
	CGRect b = self.view.bounds;
	return [TGStickerPanelView preferredHeightForLandscape:
			(b.size.width > b.size.height)];
}

- (void)shiftForKeyboardHeight:(CGFloat)height {
	self.keyboardInset = height;

	if (self.input && self.composerLineHeight > 0)
		self.composerTextHeight =
			[self composerTextHeightForContent:self.input.contentSize.height];
	[self layoutChatStackAnimated:YES
						 duration:(self.keyboardDuration > 0 ? self.keyboardDuration : 0.25)
							curve:self.keyboardCurve];
}

- (void)layoutChatStackAnimated:(BOOL)animated
					   duration:(NSTimeInterval)duration
						  curve:(UIViewAnimationCurve)curve {
	CGRect b = self.view.bounds;
	CGFloat height = self.keyboardInset;
	CGFloat barHeight = [self inputBarHeight];
	BOOL wasAtBottom = [self historyIsAtBottom];

	void (^place)(void) = ^{
		TGChatStackInputs inputs;
		inputs.bounds = b.size;
		inputs.keyboardHeight = height;
		inputs.barHeight = barHeight;
		inputs.hasStickerPanel = self.stickerPanel != nil;
		inputs.stickerDockHeight = inputs.hasStickerPanel ? [self stickerPanelDockHeight] : 0;
		inputs.stickerPanelOverKeyboard = self.stickerPanelSearching && self.keyboardOnScreen;
		inputs.actionBar = TGChatStackStripOf(self.actionBarView, NO);
		inputs.composeBanner = TGChatStackStripOf(self.composeBanner, NO);
		inputs.stickerSuggestions = TGChatStackStripOf(self.stickerSuggestions, YES);
		inputs.mentionSuggestions = TGChatStackStripOf(self.mentionSuggestions.view, YES);
		inputs.inlineQueryStrip = TGChatStackStripOf(self.inlineQueryStrip.view, YES);
		inputs.selectionPanel = self.selectionPanel.frame;
		inputs.recordPanel = self.recordPanel.frame;
		TGChatStackFrames frames = TGChatStackFramesMake(inputs);

		self.inputBar.frame = frames.inputBar;
		self.table.frame = frames.table;
		[self layoutComposerSubviews];
		if (inputs.actionBar.shown)
			self.actionBarView.frame = frames.actionBar;
		if (inputs.composeBanner.shown)
			self.composeBanner.frame = frames.composeBanner;
		if (inputs.stickerSuggestions.shown) {
			self.stickerSuggestions.frame = frames.stickerSuggestions;
			[self.view bringSubviewToFront:self.stickerSuggestions];
		}
		if (inputs.mentionSuggestions.shown) {
			self.mentionSuggestions.view.frame = frames.mentionSuggestions;
			[self.view bringSubviewToFront:self.mentionSuggestions.view];
			[self updateMentionSuggestionsRule];
		}
		if (inputs.inlineQueryStrip.shown) {
			self.inlineQueryStrip.view.frame = frames.inlineQueryStrip;
			[self.view bringSubviewToFront:self.inlineQueryStrip.view];
			[self updateInlineQueryStripRule];
		}
		if (self.stickerPanel)
			self.stickerPanel.frame = frames.stickerPanel;
		[self layoutFloatingButtons];
		[self centreEmptyPlate];
		if (self.selectionPanel)
			self.selectionPanel.frame = frames.selectionPanel;
		if (self.recordPanel.superview)
			self.recordPanel.frame = frames.recordPanel;
	};
	void (^settle)(BOOL) = ^(BOOL done) {
		if (wasAtBottom)
			[self scrollToBottomAnimated:NO];
		[self updateScrollDownButton];
	};

	if (!animated) {
		place();
		settle(YES);
		return;
	}
	[UIView animateWithDuration:duration delay:0.0
						options:((UIViewAnimationOptions)(curve << 16) |
									UIViewAnimationOptionBeginFromCurrentState)
					 animations:place
					 completion:settle];
}

@end
