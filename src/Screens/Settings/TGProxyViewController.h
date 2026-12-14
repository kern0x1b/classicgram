#import "TGProxyController.h"
#import "TDProxyType.h"

NSString *TGProxyKindTitle(TDProxyTypeKind kind);

@interface TGProxyViewController : TGProxyController

- (instancetype)init;

+ (void)presentFormForProxyLink:(NSString *)link inNavigationController:(UINavigationController *)navigationController;

@end
