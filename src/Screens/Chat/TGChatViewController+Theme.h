#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (Theme)
- (void)loadChatTheme;
- (void)chatThemeChanged:(TGChatThemeDidChangePayload *)payload;
- (void)chatThemeCatalogChanged;

@end
