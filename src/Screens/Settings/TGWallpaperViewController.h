#import <UIKit/UIKit.h>
#import "TGWallpaperScreenController.h"

@interface TGWallpaperViewController : TGWallpaperScreenController

- (instancetype)init;

+ (NSArray *)wallpaperColourNames;
+ (NSArray *)wallpaperColourValues;
+ (NSArray *)wallpaperGradientNames;
+ (NSArray *)wallpaperGradientValues;

@end
