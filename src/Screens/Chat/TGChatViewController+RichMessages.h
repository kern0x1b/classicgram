#import "TGChatViewControllerInternal.h"

@interface TGChatViewController (RichMessages)
- (void)openInstantView:(NSString *)url;
- (void)openInstantView:(NSString *)url fallbackURL:(NSString *)fallbackURL;
- (void)pushRichMessageReaderWithBlocks:(NSArray *)blocks title:(NSString *)title;
- (void)openRichMessage:(TGMessagePresentation *)m;

@end
