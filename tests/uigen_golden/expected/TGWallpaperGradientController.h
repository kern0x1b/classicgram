#import "TGTableScreenController.h"
#import "TGWallpaperGradientBridge.h"

@interface TGWallpaperGradientController : TGTableScreenController

@property (nonatomic, weak) id<TGWallpaperGradientBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGWallpaperGradientBridge>)bridge;

@end
