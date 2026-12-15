#import "TGProxyViewController.h"

@class TDAddedProxy;
@class TGProxyModels;

@interface TGProxyViewController (Data)

- (void)loadModelsWithCompletion:(void (^)(TGProxyModels *container, NSError *error))completion;
- (void)reload;
- (NSDictionary *)directModel;
- (NSArray *)proxyModels;
- (void)refreshListModels;
- (TDAddedProxy *)enabledProxy;
- (TDAddedProxy *)proxyWithId:(NSInteger)proxyId;

@end
