#import "TGTableScreenController.h"
#import "TGStickersBridge.h"

@interface TGStickersController : TGTableScreenController

@property (nonatomic, weak) id<TGStickersBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGStickersBridge>)bridge;

@end
