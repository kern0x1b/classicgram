#import "TGTableScreenController.h"
#import "TGAgeVerificationBridge.h"

@interface TGAgeVerificationController : TGTableScreenController

@property (nonatomic, weak) id<TGAgeVerificationBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGAgeVerificationBridge>)bridge;

@end
