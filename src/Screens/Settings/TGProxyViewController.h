#import "TGProxyController.h"

/// Title of a proxy kind from TGNetworkProxyKind. An unsupported proxy reads as "Unsupported proxy".
NSString *TGProxyKindTitle(NSString *kind);

@interface TGProxyViewController : TGProxyController

- (instancetype)init;

+ (void)presentFormForProxyLink:(NSString *)link inNavigationController:(UINavigationController *)navigationController;

@end
