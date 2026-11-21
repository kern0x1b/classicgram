#import "TGTableScreenController.h"
#import "TGPrivacyRuleBridge.h"

@interface TGPrivacyRuleController : TGTableScreenController

@property (nonatomic, weak) id<TGPrivacyRuleBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGPrivacyRuleBridge>)bridge;

@end
