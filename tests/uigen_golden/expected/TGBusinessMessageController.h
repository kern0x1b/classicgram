#import "TGTableScreenController.h"
#import "TGBusinessMessageBridge.h"

@interface TGBusinessMessageController : TGTableScreenController

@property (nonatomic, weak) id<TGBusinessMessageBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGBusinessMessageBridge>)bridge;

@end
