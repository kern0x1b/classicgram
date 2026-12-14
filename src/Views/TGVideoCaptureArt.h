#import <UIKit/UIKit.h>

@interface TGVideoCaptureArt : NSObject

+ (CGFloat)shutterSide;
+ (CGFloat)muteSide;
+ (CGFloat)lockWidth;
+ (CGFloat)lockHeight;
+ (CGFloat)controlSide;

+ (UIColor *)recordColour;
+ (UIColor *)hintColour;
+ (UIColor *)discardColour;

+ (UIImage *)shutterRecording:(BOOL)recording pressed:(BOOL)pressed;
+ (UIImage *)muteBadge;
+ (UIImage *)lockPlateEngaged:(BOOL)engaged;
+ (UIImage *)stopPressed:(BOOL)pressed;
+ (UIImage *)plateNamed:(NSString *)name tint:(UIColor *)tint;

@end
