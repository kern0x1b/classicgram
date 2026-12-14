#import "TGAlertView.h"
#import "TGChatViewController.h"
#import "TGChatViewControllerInternal.h"
#import "TDLib.h"
#import "TGBusinessService.h"
#import "TGClient.h"
#import "TGClient+Messages.h"
#import "TGMentionSuggestionViewController.h"
#import "TGSnackbar.h"
#import "TGStrings.h"
#import "TGQuickReplyTrigger.h"
#import "TDQuickReplyShortcut.h"

@implementation TGChatViewController (QuickReplyAutocomplete)

- (BOOL)quickReplyAutocompleteEligible {
	return self.chatId != 0 && self.composeMode != TGComposeModeEdit;
}

- (BOOL)updateQuickReplySuggestions {
	if (![self quickReplyAutocompleteEligible]) {
		self.quickReplySuggestionsActive = NO;
		return NO;
	}
	NSString *text = self.input.text;
	NSRange trigger = TGQuickReplyTriggerRangeInText(text, self.input.selectedRange.location);
	if (trigger.location == NSNotFound) {
		if (self.quickReplySuggestionsActive) {
			self.quickReplySuggestionsActive = NO;
			[self clearMentionSuggestions];
		}
		return NO;
	}

	NSArray<TDQuickReplyShortcut *> *shortcuts = [TGBusinessService quickReplyShortcuts];
	if (!shortcuts.count) {
		[TGBusinessService loadQuickReplyShortcuts];
		return NO;
	}
	NSArray<TDQuickReplyShortcut *> *matches = TGQuickReplyMatches(shortcuts,
		[text substringWithRange:NSMakeRange(1, trigger.length - 1)]);
	if (!matches.count) {
		if (self.quickReplySuggestionsActive) {
			self.quickReplySuggestionsActive = NO;
			[self clearMentionSuggestions];
		}
		return NO;
	}

	self.quickReplySuggestionsActive = YES;
	[self showMentionCandidates:matches];
	return YES;
}

- (void)sendQuickReplyCandidate:(TDQuickReplyShortcut *)candidate {
	NSInteger shortcutId = candidate.identifier;
	if (shortcutId <= 0 || !self.chatId)
		return;
	self.quickReplySuggestionsActive = NO;
	[self clearMentionSuggestions];
	self.input.text = @"";
	[self inputChanged];
	__weak typeof(self) weakSelf = self;
	[TGBusinessService sendQuickReplyShortcutWithChatId:self.chatId shortcutId:(int32_t)shortcutId completion:^(__unused TDMessages *messages, TDError *error) {
		TGChatViewController *strongSelf = weakSelf;
		if (!strongSelf || !error)
			return;
		[[[TGAlertView alloc] initWithTitle:TGStr_Alert_Title_Toast_CouldNotSendQuickReply() message:nil delegate:nil cancelButtonTitle:TGStr_Common_OK() otherButtonTitles:nil] show];
	}];
}

@end
