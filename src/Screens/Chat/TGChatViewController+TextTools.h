#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (TextTools)
- (void)runTextToolAtIndex:(NSInteger)index;
- (void)runAiRewriteStyleAtIndex:(NSInteger)index;
- (NSString *)fragmentOf:(NSString *)text entity:(TDTextEntity *)entity;
- (NSString *)entityKindNameOf:(TDTextEntity *)entity;
- (void)showTextTools;
- (NSString *)composerText;

@end
