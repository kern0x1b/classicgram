#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Stickers)
- (void)showGifPicker;
- (void)showQuickReplies;
- (void)toggleStickerPanel;
- (void)openStickerSetWithId:(int64_t)setId;

@end
