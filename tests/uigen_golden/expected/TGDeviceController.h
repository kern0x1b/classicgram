#import "TGTableScreenController.h"
#import "TGDeviceBridge.h"

@interface TGDeviceController : TGTableScreenController

@property (nonatomic, weak) id<TGDeviceBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGDeviceBridge>)bridge;

@end
