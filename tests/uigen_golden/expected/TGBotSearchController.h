#import "TGTableScreenController.h"
#import "TGBotSearchBridge.h"

@interface TGBotSearchController : TGTableScreenController

@property (nonatomic, weak) id<TGBotSearchBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGBotSearchBridge>)bridge;

@end
