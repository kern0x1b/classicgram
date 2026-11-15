#import "TGTableScreenController.h"
#import "TGTextSizeBridge.h"

@interface TGTextSizeController : TGTableScreenController

@property (nonatomic, weak) id<TGTextSizeBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGTextSizeBridge>)bridge;

@end
