#import "TGTableScreenController.h"

@interface TGProxyViewController : TGTableScreenController

- (instancetype)init;

+ (void)presentFormForProxyLink:(NSString *)link inNavigationController:(UINavigationController *)navigationController;

@end
