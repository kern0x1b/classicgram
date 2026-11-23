#import "TGTableScreenController.h"
#import "TGAppLanguageBridge.h"

@interface TGAppLanguageController : TGTableScreenController

@property (nonatomic, weak) id<TGAppLanguageBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGAppLanguageBridge>)bridge;

@end
