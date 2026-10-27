#import <UIKit/UIKit.h>
#import "TGTableScreenController.h"

@interface TGWallpaperViewController : TGTableScreenController

- (instancetype)init;

+ (NSArray *)wallpaperColourNames;
+ (NSArray *)wallpaperColourValues;
+ (NSArray *)wallpaperGradientNames;
+ (NSArray *)wallpaperGradientValues;

@end
