#import "TGTableScreenController.h"
#import "TGMessageInfoBridge.h"

@interface TGMessageInfoController : TGTableScreenController

@property (nonatomic, weak) id<TGMessageInfoBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGMessageInfoBridge>)bridge;

@end
