#import "TGProxyViewController.h"

@class TDAddedProxy;

@interface TGProxyViewController (Data)

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion;
- (void)reload;
- (NSDictionary *)directModel;
- (NSArray *)proxyModels;
- (void)refreshListModels;
- (TDAddedProxy *)enabledProxy;
- (TDAddedProxy *)proxyWithId:(NSInteger)proxyId;

@end
