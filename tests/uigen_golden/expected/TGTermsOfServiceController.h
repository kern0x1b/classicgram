#import "TGTableScreenController.h"
#import "TGTermsOfServiceBridge.h"

@interface TGTermsOfServiceController : TGTableScreenController

@property (nonatomic, weak) id<TGTermsOfServiceBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGTermsOfServiceBridge>)bridge;

@end
