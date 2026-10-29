#import <Foundation/Foundation.h>

@class TDBackground;

NS_ASSUME_NONNULL_BEGIN

NSString * _Nullable TGWallpaperColourWord(TDBackground *background);
NSString *TGWallpaperTitleForBackground(TDBackground *background, NSInteger index);
NSString *TGWallpaperDetailForBackground(TDBackground *background);

NS_ASSUME_NONNULL_END
