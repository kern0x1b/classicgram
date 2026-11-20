#import "TGTableScreenController.h"
#import "TGReactionListBridge.h"

@interface TGReactionListController : TGTableScreenController

@property (nonatomic, weak) id<TGReactionListBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGReactionListBridge>)bridge;

@end
