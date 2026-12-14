#import "TGProxyViewController.h"

@class TDAddedProxy;

@interface TGProxyViewController (Actions)

- (void)enableProxy:(TDAddedProxy *)proxy;
- (void)disable;
- (void)deleteProxy:(TDAddedProxy *)proxy;
- (void)shareLinkForProxy:(TDAddedProxy *)proxy;

@end
