#import "TGTableScreenController.h"
#import "TGPrepaidGiveawayEditorBridge.h"

@interface TGPrepaidGiveawayEditorController : TGTableScreenController

@property (nonatomic, weak) id<TGPrepaidGiveawayEditorBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGPrepaidGiveawayEditorBridge>)bridge;

@end
