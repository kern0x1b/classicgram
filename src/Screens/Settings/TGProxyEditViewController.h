#import "TGProxyEditController.h"

@class TDAddedProxy;

@interface TGProxyEditViewController : TGProxyEditController
@property (nonatomic, strong) TDAddedProxy *existing;
@property (nonatomic, copy) void (^onSaved)(void);
@property (nonatomic, strong) NSString *initialLink;
@end
