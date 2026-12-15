#import "TGProxyViewController.h"
@class TGQRViewController;

@interface TGProxyViewController (Import)

- (BOOL)looksLikeProxyLink:(NSString *)payload;
- (void)openProxyFormForScannedLink:(NSString *)link scanner:(TGQRViewController *)scanner;
- (void)scanProxyCode;
- (void)addFromPasteboardLink;

@end
