#import "TGTableScreenController.h"
#import "TGColourBridge.h"

@interface TGColourController : TGTableScreenController

@property (nonatomic, weak) id<TGColourBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGColourBridge>)bridge;

@end
