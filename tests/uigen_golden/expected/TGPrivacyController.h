#import "TGTableScreenController.h"
#import "TGPrivacyBridge.h"

@interface TGPrivacyController : TGTableScreenController

@property (nonatomic, weak) id<TGPrivacyBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGPrivacyBridge>)bridge;

@end
