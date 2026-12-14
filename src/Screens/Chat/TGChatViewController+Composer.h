#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Composer)
- (void)buildInputBar:(CGRect)b;
- (CGFloat)inputBarHeight;
- (CGFloat)composerTextHeightForContent:(CGFloat)content;
- (void)layoutComposerSubviews;
- (void)remeasureComposerForNewWidth;
- (void)sendTapped;
- (void)refreshComposerCustomEmojiOverlay;
- (void)adjustPendingCustomEmojiForRange:(NSRange)range replacementLength:(NSInteger)length;
- (NSArray *)customEmojiEntitiesForOriginalText:(NSString *)original
									 sentAsText:(NSString *)sent;
- (void)adjustPendingMentionRunsForRange:(NSRange)range replacementLength:(NSInteger)length;
- (NSArray *)mentionNameEntitiesForOriginalText:(NSString *)original
									  sentAsText:(NSString *)sent;
- (void)seedPendingStyleEntitiesFromMessage:(TGMessagePresentation *)m;
- (void)adjustPendingStyleEntitiesForRange:(NSRange)range replacementLength:(NSInteger)length;
- (NSArray *)styleEntitiesForOriginalText:(NSString *)original
								sentAsText:(NSString *)sent;
- (void)applyMicButtonGlyph;

@end
