#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (MentionAutocomplete)
- (BOOL)mentionAutocompleteEligible;
- (void)updateMentionSuggestions;
- (void)showMentionCandidates:(NSArray *)candidates;
- (void)buildMentionSuggestions;
- (void)updateMentionSuggestionsRule;
- (void)clearMentionSuggestions;
- (void)insertMentionCandidate:(TDUser *)candidate;

@end
