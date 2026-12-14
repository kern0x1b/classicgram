#import "TDError.h"
#import "TDLib.h"
#import "TGGroupsDerivation.h"
#import "TGClient+ChatManagement.h"
#import "TGChatViewController.h"
#import "TGChatViewControllerInternal.h"
#import "TGClient.h"
#import "TGClient+Groups.h"
#import "TGMentionSuggestionViewController.h"
#import "TGMentionTrigger.h"
#import "TGTheme.h"
#import "TGSettingsService.h"
#import "TGGroupService.h"

static const NSInteger kMentionSuggestionLimit = 24;
static const NSTimeInterval kMentionSuggestionDebounce = 0.35;

@implementation TGChatViewController (MentionAutocomplete)

- (BOOL)mentionAutocompleteEligible {
	return self.group && self.chatId != 0 &&
		self.chatId != [TGSettingsService savedMessagesChatId];
}

- (void)textViewDidChangeSelection:(UITextView *)textView {
	if (textView == self.input)
		[self updateMentionSuggestions];
}

- (void)updateMentionSuggestions {
	if ([self updateQuickReplySuggestions])
		return;

	if ([self updateInlineBotQueryTrigger])
		return;

	if (![self mentionAutocompleteEligible]) {
		[self clearMentionSuggestions];
		return;
	}

	NSString *text = self.input.text;
	NSRange caret = self.input.selectedRange;
	NSRange trigger = TGMentionTriggerRangeInText(text, caret.location);
	if (trigger.location == NSNotFound) {
		[self clearMentionSuggestions];
		return;
	}
	if (NSEqualRanges(trigger, self.mentionTriggerRange))
		return;

	self.mentionTriggerRange = trigger;
	NSString *query = [text substringWithRange:
			NSMakeRange(trigger.location + 1, trigger.length - 1)];

	self.mentionQueryGeneration++;
	NSUInteger generation = self.mentionQueryGeneration;
	int64_t chatId = self.chatId;

	__weak typeof(self) weakSelf = self;
	dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kMentionSuggestionDebounce * NSEC_PER_SEC)),
		dispatch_get_main_queue(), ^{
			TGChatViewController *strongSelf = weakSelf;
			if (!strongSelf || generation != strongSelf.mentionQueryGeneration)
				return;
			[TGGroupService mentionCandidatesInGroup:chatId
												  query:query
												  limit:kMentionSuggestionLimit
											 completion:^(NSArray<TDUser *> *candidates, TDError *error) {
												 TGChatViewController *innerSelf = weakSelf;
												 if (!innerSelf || generation != innerSelf.mentionQueryGeneration)
													 return;
												 if (![innerSelf mentionAutocompleteEligible])
													 return;
												 NSRange stillTrigger = TGMentionTriggerRangeInText(
													 innerSelf.input.text, innerSelf.input.selectedRange.location);
												 if (stillTrigger.location == NSNotFound ||
													 !NSEqualRanges(stillTrigger, innerSelf.mentionTriggerRange))
													 return;
												 if (error) {
													 [innerSelf clearMentionSuggestions];
													 return;
												 }
												 [innerSelf showMentionCandidates:candidates];
											 }];
		});
}

- (void)showMentionCandidates:(NSArray *)candidates {
	if (!self.mentionSuggestions) {
		if (!self.inputBar)
			return;
		[self buildMentionSuggestions];
	}
	TGMentionSuggestionViewController *suggestions = self.mentionSuggestions;
	CGFloat height = [suggestions heightForCandidateCount:candidates.count];
	CGRect frame = suggestions.view.frame;
	frame.size.height = height;
	suggestions.view.frame = frame;
	[suggestions showCandidates:candidates];
	[self updateMentionSuggestionsRule];
	[self layoutChatStackAnimated:NO duration:0 curve:UIViewAnimationCurveEaseInOut];
}

- (void)updateMentionSuggestionsRule {
	UIView *view = self.mentionSuggestions.view;
	CGFloat pixel = 1.0f / [UIScreen mainScreen].scale;
	self.mentionSuggestionsRule.frame = CGRectMake(view.frame.origin.x, view.frame.origin.y - pixel,
		view.frame.size.width, pixel);
	self.mentionSuggestionsRule.hidden = view.hidden;
	[self.view bringSubviewToFront:self.mentionSuggestionsRule];
}

- (void)buildMentionSuggestions {
	CGRect b = self.view.bounds;
	TGMentionSuggestionViewController *suggestions = [[TGMentionSuggestionViewController alloc] init];
	CGFloat height = [suggestions heightForCandidateCount:1];
	[self addChildViewController:suggestions];
	suggestions.view.frame = CGRectMake(0, CGRectGetMinY(self.inputBar.frame) - height,
		b.size.width, height);
	suggestions.view.autoresizingMask = UIViewAutoresizingFlexibleWidth |
		UIViewAutoresizingFlexibleTopMargin;
	suggestions.view.hidden = YES;
	[self.view addSubview:suggestions.view];
	[suggestions didMoveToParentViewController:self];

	UIView *rule = [[UIView alloc] initWithFrame:CGRectZero];
	rule.backgroundColor = [[TGTheme shared] separatorColour];
	rule.autoresizingMask = UIViewAutoresizingFlexibleWidth |
		UIViewAutoresizingFlexibleTopMargin;
	rule.hidden = YES;
	[self.view addSubview:rule];
	self.mentionSuggestionsRule = rule;
	self.mentionSuggestions = suggestions;

	__weak typeof(self) weakSelf = self;
	suggestions.onCandidatePicked = ^(id candidate) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (strongSelf.quickReplySuggestionsActive) {
			[strongSelf sendQuickReplyCandidate:candidate];
			return;
		}
		[strongSelf insertMentionCandidate:candidate];
	};
	suggestions.onVisibilityChanged = ^(__unused BOOL visible) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf updateMentionSuggestionsRule];
		[strongSelf layoutChatStackAnimated:NO duration:0 curve:UIViewAnimationCurveEaseInOut];
	};
}

- (void)clearMentionSuggestions {
	self.mentionTriggerRange = NSMakeRange(NSNotFound, 0);
	self.mentionQueryGeneration++;
	if (self.mentionSuggestions)
		[self.mentionSuggestions clear];
}

- (void)insertMentionCandidate:(TDUser *)candidate {
	NSRange trigger = self.mentionTriggerRange;
	NSString *text = self.input.text;
	if (trigger.location == NSNotFound || NSMaxRange(trigger) > text.length) {
		[self clearMentionSuggestions];
		return;
	}

	NSString *username = TGMentionCandidateUsername(candidate);
	NSString *name = TGMentionCandidateName(candidate);
	int64_t userId = candidate.identifier;

	NSString *replacement = nil;
	NSString *mentionText = nil;
	if (username.length) {
		replacement = [NSString stringWithFormat:@"@%@ ", username];
	} else if (name.length && userId != 0) {
		mentionText = name;
		replacement = [name stringByAppendingString:@" "];
	}

	if (!replacement.length) {
		[self clearMentionSuggestions];
		return;
	}

	NSInteger insertionStart = trigger.location;
	NSString *replaced = [text stringByReplacingCharactersInRange:trigger withString:replacement];

	[self adjustPendingCustomEmojiForRange:trigger replacementLength:(NSInteger)replacement.length];
	[self adjustPendingMentionRunsForRange:trigger replacementLength:(NSInteger)replacement.length];

	if (mentionText.length) {
		[self.pendingMentionRuns addObject:@{
			@"range" : [NSValue valueWithRange:NSMakeRange(insertionStart, mentionText.length)],
			@"userId" : @(userId),
			@"text" : mentionText,
		}];
	}

	self.input.text = replaced;
	self.input.selectedRange = NSMakeRange(insertionStart + replacement.length, 0);
	[self clearMentionSuggestions];
	[self inputChanged];
}

@end
