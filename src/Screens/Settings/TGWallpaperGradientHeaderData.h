#import <Foundation/Foundation.h>
#import "TGTableSlot.h"

@interface TGWallpaperGradientHeaderData : NSObject

@property (nonatomic, readonly, assign) NSInteger top;
@property (nonatomic, readonly, assign) NSInteger bottom;
@property (nonatomic, readonly, assign) NSInteger rotation;

+ (instancetype)dataWithTop:(NSInteger)top bottom:(NSInteger)bottom rotation:(NSInteger)rotation;

@end

@interface TGWallpaperGradientHeaderData (TGTableSlot) <TGTableSlotData>

@end
