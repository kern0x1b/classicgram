#import <UIKit/UIKit.h>
#import "TGTableSlot.h"

@protocol TGWallpaperGradientHeaderDelegate <NSObject>

- (void)wallpaperGradientHeaderDidTapPreview;
- (void)wallpaperGradientHeaderDidTapSwatchForTop:(BOOL)isTop fromView:(UIView *)view;

@end

@interface TGWallpaperGradientHeaderCell : UITableViewCell <TGTableSlotCell>

@end
