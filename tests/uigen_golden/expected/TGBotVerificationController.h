#import "TGTableScreenController.h"
#import "TGBotVerificationBridge.h"

@interface TGBotVerificationController : TGTableScreenController

@property (nonatomic, weak) id<TGBotVerificationBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGBotVerificationBridge>)bridge;

@end
