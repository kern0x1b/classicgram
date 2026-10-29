#import "TGWallpaperGradientScreenController.h"

@class TDBackground;

@interface TGWallpaperGradientViewController : TGWallpaperGradientScreenController

@property (nonatomic, assign) NSInteger topColor;
@property (nonatomic, assign) NSInteger bottomColor;
@property (nonatomic, assign) NSInteger rotation;
@property (nonatomic, copy) void (^onApplied)(TDBackground *background);

@end
