#import "TGTableScreenController.h"

@interface TGWallpaperGradientViewController : TGTableScreenController

@property (nonatomic, assign) NSInteger topColor;
@property (nonatomic, assign) NSInteger bottomColor;
@property (nonatomic, assign) NSInteger rotation;
@property (nonatomic, copy) void (^onApplied)(NSDictionary *background);

@end
