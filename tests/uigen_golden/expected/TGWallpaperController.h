#import "TGTableScreenController.h"
#import "TGWallpaperBridge.h"

@interface TGWallpaperController : TGTableScreenController

@property (nonatomic, weak) id<TGWallpaperBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGWallpaperBridge>)bridge;

@end
