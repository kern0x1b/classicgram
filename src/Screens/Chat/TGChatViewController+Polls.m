#import "TGChatViewController.h"
#import "TGChatViewControllerInternal.h"
#import "TGMessageService.h"
#import "TGMessageModel.h"
#import "TGAlertView.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGPollComposerViewController.h"
#import "TGSnackbar.h"
#import "TGTheme.h"

@implementation TGChatViewController (Polls)

- (void)showPollComposer {
	if (self.postingBlocked)
		return;
	if (self.composerState && !self.composerState.canSendPolls)
		return;

	TGPollComposerViewController *composer = [[TGPollComposerViewController alloc] init];
	__weak typeof(self) weakSelf = self;
	composer.onSend = ^(NSString *question, NSArray *options, BOOL anonymous,
		BOOL multipleAnswers, NSInteger correctOption,
		NSString *explanation, void (^completion)(BOOL success)) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf) {
			if (completion)
				completion(NO);
			return;
		}
		[strongSelf sendComposedPollQuestion:question
							 options:options
						   anonymous:anonymous
					 multipleAnswers:multipleAnswers
				   quizCorrectOption:correctOption
					 quizExplanation:explanation
						  completion:completion];
	};
	UINavigationController *nav =
		[[UINavigationController alloc] initWithRootViewController:composer];
	if (TGChatIsPad())
		nav.modalPresentationStyle = UIModalPresentationFormSheet;
	[self presentModalViewController:nav animated:YES];
}

- (void)sendComposedPollQuestion:(NSString *)question
						 options:(NSArray *)options
					   anonymous:(BOOL)anonymous
				 multipleAnswers:(BOOL)multipleAnswers
			   quizCorrectOption:(NSInteger)quizCorrectOption
				 quizExplanation:(NSString *)quizExplanation
					  completion:(void (^)(BOOL success))completion {
	if (self.postingBlocked) {
		if (completion)
			completion(NO);
		return;
	}
	if ([self blockSendForSlowMode]) {
		if (completion)
			completion(NO);
		return;
	}
	__weak typeof(self) weakSelf = self;
	[TGMessageService sendPollWithQuestion:question
									options:options
								  anonymous:anonymous
							multipleAnswers:multipleAnswers
						  quizCorrectOption:quizCorrectOption
							quizExplanation:quizExplanation
									 toChat:self.chatId
									 thread:self.threadId
						directMessagesTopic:self.directMessagesTopicId
									replyTo:self.replyToId
								sendOptions:[self sendOptionsDictionary]
								 completion:^(__unused TDMessage *message, TDError *error) {
									 TGChatViewController *strongSelf = weakSelf;
									 if (!strongSelf) {
										 if (completion)
											 completion(error == nil);
										 return;
									 }
									 if (error) {
										 [TGSnackbar showInView:strongSelf.view
															text:TGStr_Toast_CouldNotSendPoll()
														 seconds:3
														onCommit:nil];
										 if (completion)
											 completion(NO);
										 return;
									 }
									 [strongSelf clearComposeState];
									 [strongSelf reload];
									 if (completion)
										 completion(YES);
								 }];
}

- (NSString *)bubbleCell:(TGMessageRowCell *)__unused cell
	pollOptionTitleAtIndex:(NSUInteger)index
					 atRow:(NSInteger)row {
	TGMessagePresentation *m = [self messageAtRow:row];
	NSArray<TDPollOption *> *options = TGMessagePoll(m).options;
	if (index >= options.count)
		return nil;
	return options[index].text.text;
}

- (CGFloat)bubbleCell:(TGMessageRowCell *)__unused cell
	pollOptionFractionAtIndex:(NSUInteger)index
						atRow:(NSInteger)row {
	TGMessagePresentation *m = [self messageAtRow:row];
	NSArray<TDPollOption *> *options = TGMessagePoll(m).options;
	if (index >= options.count)
		return 0;
	return options[index].votePercentage / 100.0f;
}

- (NSInteger)bubbleCell:(TGMessageRowCell *)__unused cell
	pollOptionPercentValueAtIndex:(NSUInteger)index
							atRow:(NSInteger)row {
	TGMessagePresentation *m = [self messageAtRow:row];
	NSArray<TDPollOption *> *options = TGMessagePoll(m).options;
	if (index >= options.count)
		return 0;
	return options[index].votePercentage;
}

- (BOOL)bubbleCell:(TGMessageRowCell *)__unused cell
	pollOptionIsChosenAtIndex:(NSUInteger)index
						atRow:(NSInteger)row {
	TGMessagePresentation *m = [self messageAtRow:row];
	NSArray<TDPollOption *> *options = TGMessagePoll(m).options;
	if (index >= options.count)
		return NO;
	int64_t messageId = m.message.identifier;
	NSMutableSet *pendingSelection = messageId ? self.pollPendingSelections[@(messageId)] : nil;
	if (pendingSelection)
		return [pendingSelection containsObject:@(index)];
	return options[index].isChosen;
}

- (NSString *)pollSubtitleFor:(TGMessagePresentation *)m {
	TDPoll *poll = TGMessagePoll(m);
	BOOL closed = poll.isClosed;
	NSInteger total = poll.totalVoterCount;
	NSString *count = total == 0
		? (closed ? TGStr_Chat_Poll_NoVotes() : TGStr_Chat_Poll_NoVotesYet())
		: TGStr_Chat_Poll_VotedCount(total);
	if (closed)
		return TGStr_Chat_Poll_FinalResults(count);
	NSString *kind = poll.isAnonymous ? TGStr_Chat_Poll_Anonymous() : TGStr_Chat_Poll_Public();
	return [NSString stringWithFormat:@"%@  ·  %@", kind, count];
}

- (void)bubbleCell:(TGMessageRowCell *)__unused cell
	didTapPollOptionAtIndex:(NSUInteger)index
					  atRow:(NSInteger)row {
	TGMessagePresentation *m = [self messageAtRow:row];
	TDPoll *poll = TGMessagePoll(m);
	if (poll.isClosed)
		return;
	int64_t messageId = m.message.identifier;
	if (!messageId)
		return;
	NSArray<TDPollOption *> *options = TGMessagePoll(m).options;
	if (index >= options.count)
		return;

	NSNumber *messageKey = @(messageId);
	if ([self.pollVotesInFlight containsObject:messageKey]) {
		[TGSnackbar showInView:self.view
						   text:TGStr_Toast_PollVoteInProgress()
						seconds:2
					   onCommit:nil];
		return;
	}

	BOOL isQuiz = poll.type.kind == TDPollTypeKindPollTypeQuiz;
	BOOL allowsRevoting = poll.allowsRevoting;
	BOOL alreadyAnswered = NO;
	for (TDPollOption *option in options) {
		if (option.isChosen) {
			alreadyAnswered = YES;
			break;
		}
	}
	if ((isQuiz || !allowsRevoting) && alreadyAnswered)
		return;

	NSArray *voteOptions;
	if (poll.allowsMultipleAnswers) {
		NSMutableSet *selected = self.pollPendingSelections[messageKey];
		if (!selected) {
			selected = [NSMutableSet set];
			for (NSUInteger i = 0; i < options.count; i++) {
				if (options[i].isChosen)
					[selected addObject:@(i)];
			}
		}
		if ([selected containsObject:@(index)])
			[selected removeObject:@(index)];
		else
			[selected addObject:@(index)];
		self.pollPendingSelections[messageKey] = selected;
		voteOptions = [selected.allObjects sortedArrayUsingSelector:@selector(compare:)];
	} else {
		voteOptions = @[ @(index) ];
	}

	[self tg_castPollVote:voteOptions forMessageId:messageId];
}

- (void)retractPollVoteForRow:(NSInteger)row {
	TGMessagePresentation *m = [self messageAtRow:row];
	int64_t messageId = m.message.identifier;
	if (!messageId)
		return;
	NSNumber *messageKey = @(messageId);
	if ([self.pollVotesInFlight containsObject:messageKey])
		return;

	[self.pollPendingSelections removeObjectForKey:messageKey];
	[self tg_castPollVote:@[] forMessageId:messageId];
}

- (void)tg_castPollVote:(NSArray *)voteOptions forMessageId:(int64_t)messageId {
	NSNumber *messageKey = @(messageId);
	[self.pollVotesInFlight addObject:messageKey];
	__weak typeof(self) weakSelf = self;
	[TGMessageService setPollAnswerWithChatId:self.chatId messageId:messageId optionIds:voteOptions completion:^(__unused TDOk *ok, TDError *error) {
						  TGChatViewController *strongSelf = weakSelf;
						  if (!strongSelf)
							  return;
						  [strongSelf.pollVotesInFlight removeObject:messageKey];
						  [strongSelf.pollPendingSelections removeObjectForKey:messageKey];
						  if (error) {
							  [TGSnackbar showInView:strongSelf.view
												 text:TGStr_Toast_CouldNotVotePoll()
											  seconds:3
											 onCommit:nil];
						  }
						  [strongSelf tg_invalidateLayoutForMessageId:messageId];
						  [strongSelf.table reloadData];
					  }];
	[self tg_invalidateLayoutForMessageId:messageId];
	[self.table reloadData];
}

- (void)promptAddPollOptionForRow:(NSInteger)row {
	TGMessagePresentation *m = [self messageAtRow:row];
	int64_t messageId = m.message.identifier;
	if (!messageId)
		return;

	self.pollAddMessageId = messageId;
	__weak typeof(self) weakSelf = self;
	__block __weak TGAlertView *weakAlert = nil;
	TGAlertView *ask = [[TGAlertView alloc]
			initWithTitle:TGStr_CreatePoll_AddOption()
				  message:nil
		cancelButtonTitle:TGStr_Common_Cancel()
			okButtonTitle:TGStr_Common_OK()
		  completionBlock:^(bool okButtonPressed) {
			  [weakSelf handlePollAddOptionAlert:weakAlert okButtonPressed:okButtonPressed];
		  }];
	weakAlert = ask;
	if ([ask respondsToSelector:@selector(setAlertViewStyle:)])
		ask.alertViewStyle = UIAlertViewStylePlainTextInput;
	[ask show];
}

- (void)handlePollAddOptionAlert:(TGAlertView *)alertView okButtonPressed:(bool)okButtonPressed {
	int64_t messageId = self.pollAddMessageId;
	self.pollAddMessageId = 0;
	if (!okButtonPressed || !messageId)
		return;
	NSString *text = [self textInAlert:alertView];
	if (!text.length)
		return;

	__weak typeof(self) weakSelf = self;
	[TGMessageService addPollOptionText:text
								inMessage:messageId
									 chat:self.chatId
							   completion:^(TDError *error) {
								   TGChatViewController *strongSelf = weakSelf;
								   if (!strongSelf)
									   return;
								   if (error) {
									   [TGSnackbar showInView:strongSelf.view
														  text:TGStr_Toast_CouldNotAddPollOption()
													   seconds:3
													  onCommit:nil];
									   return;
								   }
								   [strongSelf reload];
							   }];
}


- (void)installPollHandler {
	if (self.pollObserverToken)
		return;
	__weak typeof(self) weakSelf = self;
	self.pollObserverToken = [TGPollDidChange
		observeOnMainQueue:^(TGPollDidChangePayload *payload) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		NSIndexSet *changed = nil;
		NSArray *merged = TGMessagesWithUpdatedPoll(strongSelf.messages,
				payload.poll, &changed);
		if (!changed.count)
			return;
		strongSelf.messages = [merged mutableCopy];
		[changed enumerateIndexesUsingBlock:^(NSUInteger index, BOOL *stop) {
			(void)stop;
			TGMessagePresentation *message = strongSelf.messages[index];
			[strongSelf tg_invalidateLayoutForMessageId:message.message.identifier];
		}];
		[strongSelf.table reloadData];
	}];
}

@end
