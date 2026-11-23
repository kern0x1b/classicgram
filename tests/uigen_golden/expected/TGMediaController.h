#import "TGTableScreenController.h"
#import "TGMediaBridge.h"

@interface TGMediaController : TGTableScreenController

@property (nonatomic, weak) id<TGMediaBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGMediaBridge>)bridge;

@end
