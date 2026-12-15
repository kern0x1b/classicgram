#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (InteractionEvents)
- (void)customReactionEmojiResolved;
- (void)savedMessagesTagLabelsChanged;
- (void)interactionInfoChanged:(TGMessageInteractionInfoDidChangePayload *)payload;

@end
