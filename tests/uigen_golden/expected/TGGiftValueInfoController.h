#import "TGTableScreenController.h"
#import "TGGiftValueInfoBridge.h"

@interface TGGiftValueInfoController : TGTableScreenController

@property (nonatomic, weak) id<TGGiftValueInfoBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGGiftValueInfoBridge>)bridge;

@end
