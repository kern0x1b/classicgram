#import "TGTableScreenController.h"
#import "TGFileDetailsBridge.h"

@interface TGFileDetailsController : TGTableScreenController

@property (nonatomic, weak) id<TGFileDetailsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGFileDetailsBridge>)bridge;

@end
