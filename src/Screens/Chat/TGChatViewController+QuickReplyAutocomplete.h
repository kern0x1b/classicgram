#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (QuickReplyAutocomplete)
- (BOOL)updateQuickReplySuggestions;
- (void)sendQuickReplyCandidate:(TDQuickReplyShortcut *)candidate;

@end
