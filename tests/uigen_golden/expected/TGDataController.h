#import "TGTableScreenController.h"
#import "TGDataBridge.h"

@interface TGDataController : TGTableScreenController

@property (nonatomic, weak) id<TGDataBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGDataBridge>)bridge;

@end
