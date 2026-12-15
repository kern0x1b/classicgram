#import "TGProxyViewController.h"

@class TDAddedProxy;

@interface TGProxyViewController (Pings)

- (void)measurePings;
- (NSString *)pingTextForProxy:(TDAddedProxy *)proxy;

@end
