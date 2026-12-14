#import "TGProxyController.h"

NSString *TGProxyKindTitle(NSString *kind);

@interface TGProxyViewController : TGProxyController

- (instancetype)init;

+ (void)presentFormForProxyLink:(NSString *)link inNavigationController:(UINavigationController *)navigationController;

@end
