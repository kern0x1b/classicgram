#import "TGProxyController.h"

@interface TGProxyViewController : TGProxyController

- (instancetype)init;

+ (void)presentFormForProxyLink:(NSString *)link inNavigationController:(UINavigationController *)navigationController;

@end
