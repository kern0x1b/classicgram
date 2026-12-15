#import "TGChatViewControllerInternal.h"

@class TGAlertView;

@interface TGChatViewController (Wallpaper)
- (void)loadChatWallpaper;
- (void)applyChatWallpaperRow:(TDBackground *)row generation:(NSUInteger)generation;
- (void)chatBackgroundChanged:(TGChatBackgroundDidChangePayload *)payload;
- (void)offerWallpaperRevertForMessage:(TGMessagePresentation *)m;
- (void)handleWallpaperRevertAlert:(TGAlertView *)alertView okButtonPressed:(bool)okButtonPressed;

@end
