#import "TGProxyViewController.h"

@interface TGProxyViewController (ListHandler)

- (void)selectModel:(NSDictionary *)model;
- (void)longPressModel:(NSDictionary *)model;
- (void)removeModel:(NSDictionary *)model;
- (void)addTapped;
- (void)scanTapped;
- (void)pasteTapped;

@end
