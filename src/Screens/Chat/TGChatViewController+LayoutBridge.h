#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (LayoutBridge) <TGBubbleCellDelegate>
- (TGRichTextPalette *)bodyPaletteFor:(TGMessagePresentation *)m;
- (NSArray *)entitiesOf:(TGMessagePresentation *)m;
- (BOOL)rowCarriesForwardAvatar:(TGMessagePresentation *)m;
- (CGFloat)maxBubbleWidthFor:(TGMessagePresentation *)m;
- (NSInteger)largeEmojiCountFor:(TGMessagePresentation *)m;
- (UIFont *)bodyFontFor:(TGMessagePresentation *)m;
- (CGFloat)bodyMaxWidthFor:(TGMessagePresentation *)m mosaic:(CGSize)mosaic picture:(CGSize)picture;
- (TGRichTextLayout *)bodyLayoutFor:(TGMessagePresentation *)m mosaic:(CGSize)mosaic picture:(CGSize)picture;
- (NSString *)bubbleTextFor:(TGMessagePresentation *)m;
- (BOOL)forwardOriginIsReachable:(TGMessagePresentation *)m;
- (TGMessagePresentation *)albumCaptionMessageAtRow:(NSInteger)row;
- (void)jumpToQuoteAtRow:(NSInteger)row;
- (void)tg_refreshLayoutContextIfNeeded;
- (void)tg_rebuildLayoutBridgeItems;
- (void)tg_invalidateLayoutForMessageId:(int64_t)messageId;
- (void)tg_invalidateLayoutForRepliesToMessageId:(int64_t)originId;
- (void)tg_invalidateLayoutForSenderNameArrived:(int64_t)userId;
- (TGChatLayoutContext *)tg_buildLayoutContext;
- (void)tg_captureLayoutContextInputs;

@end
