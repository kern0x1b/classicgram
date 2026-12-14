#import "TGProxyViewController.h"

@class TDAddedProxy;

@interface TGProxyViewController (Form)

- (void)presentFormForProxy:(TDAddedProxy *)proxy;
- (void)presentFormForProxy:(TDAddedProxy *)proxy withLink:(NSString *)link;

@end
