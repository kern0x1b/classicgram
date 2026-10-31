#import "TGReactionPickerView.h"
#import "TGReactionPickerViewInternal.h"

#import "TGReactionService.h"
#import "TGSnackbar.h"
#import "TGTheme.h"
#import "TGIcons.h"
#import "TGActionSheet.h"
#import "TGLocalization.h"
#import "TGStrings.h"

@implementation TGReactionPickerView (Interaction)

#pragma mark interaction

- (void)emojiTapped:(TGReactionStripButton *)button {
	if (_dismissed)
		return;

	NSString *emoji = button.emoji;
	if (emoji.length == 0)
		return;

	if (button.paid) {
		[self showPaidSheet];
		return;
	}

	TGReactionPickedBlock picked = self.onReactionPicked;

	if (sOpenPicker == self)
		sOpenPicker = nil;
	[self teardownAnimated:YES];

	if (self.chatId == 0 || self.messageId == 0) {
		if (picked != nil)
			picked(emoji, YES);
		return;
	}

	UIView *host = self.window ? (UIView *)self.window : nil;
	[TGReactionService toggleReaction:emoji
							onMessage:self.messageId
							   inChat:self.chatId
								  big:NO
						   completion:^(BOOL nowChosen, BOOL succeeded) {
							   if (!succeeded) {
								   if (host)
									   [TGSnackbar showInView:host
														  text:TGStr_Toast_CouldNotUpdateReaction()
													   seconds:2
													  onCommit:nil];
								   return;
							   }
							   if (picked != nil)
								   picked(emoji, nowChosen);
						   }];
}

- (void)longPressedReactionButton:(UILongPressGestureRecognizer *)recognizer {
	if (recognizer.state != UIGestureRecognizerStateBegan)
		return;
	if (_dismissed)
		return;

	TGReactionStripButton *button = (TGReactionStripButton *)recognizer.view;
	NSString *emoji = button.emoji;
	if (emoji.length == 0 || button.paid)
		return;

	UIView *host = self.window ? (UIView *)self.window : nil;
	[TGReactionService setQuickReactionEmoji:emoji
								  completion:^(BOOL ok) {
		if (!host)
			return;
		if (!ok) {
			[TGSnackbar showInView:host
							   text:TGStr_Toast_CouldNotSetQuickReaction()
							seconds:2
						   onCommit:nil];
			return;
		}
		[TGSnackbar showInView:host
						   text:TGStr_ReactionPicker_QuickReactionSet(emoji)
						seconds:2
					   onCommit:nil];
	}];
}

- (void)showPaidSheet {
	if (_dismissed || _starBalance <= 0 || _paidSheetPresented)
		return;

	NSMutableArray *actions = [[NSMutableArray alloc] init];
	long long amounts[3] = {1, 10, 50};
	for (NSInteger i = 0; i < 3; i++) {
		long long amount = amounts[i];
		if (amount > _starBalance)
			continue;
		NSString *title = TGStr_SendStarReactions_SendButtonTitle((NSInteger)amount);
		[actions addObject:[[TGActionSheetAction alloc]
							   initWithTitle:title
									  action:[NSString stringWithFormat:@"send%d", (int)amount]]];
	}
	if (actions.count == 0)
		return;

	[actions addObject:[[TGActionSheetAction alloc]
						   initWithTitle:(_paidAnonymous ? TGStr_ReactionPicker_ShowMyName() : TGStr_Conversation_InputTextAnonymousPlaceholder())
								  action:@"anonymous"]];
	[actions addObject:[[TGActionSheetAction alloc]
						   initWithTitle:TGStr_Common_Cancel()
								  action:@"cancel"
									type:TGActionSheetActionTypeCancel]];

	NSString *title = TGStr_ReactionPicker_YourStarBalance((int)_starBalance);
	_paidSheetPresented = YES;
	__weak TGReactionPickerView *weakSelf = self;
	void (^actionBlock)(id, NSString *) = ^(id target, NSString *action) {
		TGReactionPickerView *strongSelf = weakSelf;
		if (strongSelf == nil)
			return;
		[strongSelf handlePaidAction:action];
	};
	TGActionSheet *sheet = [[TGActionSheet alloc] initWithTitle:title actions:actions actionBlock:actionBlock target:self];
	UIView *sheetHost = (self.window != nil) ? (UIView *)self.window : (UIView *)self;
	[sheet tg_showFromRect:sheetHost.bounds inView:sheetHost];
}

- (void)handlePaidAction:(NSString *)action {
	_paidSheetPresented = NO;
	if ([action isEqualToString:@"anonymous"]) {
		_paidAnonymous = !_paidAnonymous;
		[self showPaidSheet];
		return;
	}
	if (![action hasPrefix:@"send"])
		return;
	long long stars = [[action substringFromIndex:4] longLongValue];
	if (stars <= 0)
		return;
	[self sendPaidStars:stars];
}

- (void)sendPaidStars:(long long)stars {
	int64_t chatId = self.chatId;
	int64_t messageId = self.messageId;
	BOOL anonymous = _paidAnonymous;
	UIView *host = self.superview;

	if (sOpenPicker == self)
		sOpenPicker = nil;
	[self teardownAnimated:YES];

	if (chatId == 0 || messageId == 0)
		return;

	void (^send)(void) = ^{
		[TGReactionService addPaidReactionToMessage:messageId
											 inChat:chatId
										  starCount:stars
										  anonymous:anonymous
										 completion:^(BOOL addOk) {
											 if (!addOk) {
												 if (host)
													 [TGSnackbar showInView:host
																	   text:TGStr_Toast_CouldNotSendPaidReaction()
																	seconds:2
																   onCommit:nil];
												 return;
											 }
											 [TGReactionService commitPaidReactionsOnMessage:messageId
																					  inChat:chatId
																				  completion:^(BOOL commitOk) {
																					  if (commitOk)
																						  return;
																					  [TGReactionService cancelPaidReactionsInChat:chatId messageId:messageId];
																					  if (host)
																						  [TGSnackbar showInView:host
																											text:TGStr_Toast_CouldNotSendPaidReaction()
																										 seconds:2
																										onCommit:nil];
																				  }];
										 }];
	};

	if (host == nil) {
		send();
		return;
	}

	NSString *text = (stars == 1)
		? TGStr_Stars_Sending1Star()
		: TGStr_Stars_SendingStarsCount((int)stars);
	[TGSnackbar showInView:host text:text seconds:kPaidUndoSeconds onCommit:send];
}

- (void)touchesEnded:(NSSet *)touches withEvent:(UIEvent *)event {
	[super touchesEnded:touches withEvent:event];
	CGPoint point = [[touches anyObject] locationInView:self];
	if (!CGRectContainsPoint(_card.frame, point)) {
		if (sOpenPicker == self)
			sOpenPicker = nil;
		[self teardownAnimated:YES];
	}
}

- (void)externalDismiss {
	if (sOpenPicker == self)
		sOpenPicker = nil;
	[self teardownAnimated:YES];
}

- (void)teardownAnimated:(BOOL)animated {
	if (_dismissed)
		return;
	_dismissed = YES;
	_paidPending = NO;
	_paidSheetPresented = NO;
	[NSObject cancelPreviousPerformRequestsWithTarget:self
											 selector:@selector(paidLookupTimedOut)
											   object:nil];
	self.onReactionPicked = nil;
	sLastHideTime = [NSDate timeIntervalSinceReferenceDate];
	[[NSNotificationCenter defaultCenter] removeObserver:self];
	if (_backgroundDismissObserverToken) {
		[[NSNotificationCenter defaultCenter] removeObserver:_backgroundDismissObserverToken];
		_backgroundDismissObserverToken = nil;
	}
	if (_orientationDismissObserverToken) {
		[[NSNotificationCenter defaultCenter] removeObserver:_orientationDismissObserverToken];
		_orientationDismissObserverToken = nil;
	}
	[_spinner stopAnimating];

	self.userInteractionEnabled = NO;

	if (!animated) {
		[self removeFromSuperview];
		return;
	}

	UIView *card = _card;
	[UIView animateWithDuration:0.2 delay:0 options:UIViewAnimationOptionBeginFromCurrentState
		animations:^{
			card.alpha = 0.0f;
		} completion:^(BOOL finished) {
			card.transform = CGAffineTransformMakeScale(0.1f, 0.1f);
			[self removeFromSuperview];
		}];
}

- (void)present {
	_card.alpha = 1.0f;
	_card.transform = CGAffineTransformMakeScale(0.1f, 0.1f);

	if ([_card.layer respondsToSelector:@selector(setRasterizationScale:)])
		_card.layer.rasterizationScale = [[UIScreen mainScreen] scale];
	_card.layer.shouldRasterize = YES;

	UIView *card = _card;
	[UIView animateWithDuration:0.142 delay:0
		options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionBeginFromCurrentState
		animations:^{
			card.transform = CGAffineTransformMakeScale(1.07f, 1.07f);
		} completion:^(BOOL finished) {
			[UIView animateWithDuration:0.08 delay:0
				options:UIViewAnimationOptionBeginFromCurrentState
				animations:^{
					card.transform = CGAffineTransformMakeScale(0.967f, 0.967f);
				} completion:^(BOOL finished2) {
					[UIView animateWithDuration:0.06 delay:0
						options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionBeginFromCurrentState
						animations:^{
							card.transform = CGAffineTransformIdentity;
						} completion:^(BOOL finished3) {
							card.layer.shouldRasterize = NO;
						}];
				}];
		}];
}

@end
