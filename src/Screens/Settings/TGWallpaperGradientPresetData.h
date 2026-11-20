#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@interface TGWallpaperGradientPresetData : NSObject

@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, assign) NSInteger top;
@property (nonatomic, readonly, assign) NSInteger bottom;
@property (nonatomic, readonly, assign) BOOL chosen;

+ (instancetype)dataWithTitle:(NSString *)title top:(NSInteger)top bottom:(NSInteger)bottom chosen:(BOOL)chosen;

@end

@interface TGWallpaperGradientPresetData (TGTableSlot) <TGTableSlotData>

@end
