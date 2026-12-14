#import "TGProxyViewController.h"

@class TDAddedProxy;

@interface TGProxyViewController (Sheet)

- (void)showSheetForProxy:(TDAddedProxy *)proxy atRowWithIdentifier:(NSString *)identifier;
- (CGRect)anchorRectForRowWithIdentifier:(NSString *)identifier;

@end
