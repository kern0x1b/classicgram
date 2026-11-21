#import "TGTableScreenController.h"
#import "TGPollComposerBridge.h"

@interface TGPollComposerController : TGTableScreenController

@property (nonatomic, weak) id<TGPollComposerBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGPollComposerBridge>)bridge;

@end
