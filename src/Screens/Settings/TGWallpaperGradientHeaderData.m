#import "TGWallpaperGradientHeaderData.h"
#import "TGWallpaperGradientHeaderCell.h"

@implementation TGWallpaperGradientHeaderData

+ (instancetype)dataWithTop:(NSInteger)top bottom:(NSInteger)bottom rotation:(NSInteger)rotation {
	TGWallpaperGradientHeaderData *data = [[self alloc] init];
	data->_top = top;
	data->_bottom = bottom;
	data->_rotation = rotation;
	return data;
}

@end

@implementation TGWallpaperGradientHeaderData (TGTableSlot)

- (Class)slotCellClass {
	return [TGWallpaperGradientHeaderCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGWallpaperGradientHeaderData class]])
		return NO;
	TGWallpaperGradientHeaderData *other = (TGWallpaperGradientHeaderData *)data;
	return self.top == other.top && self.bottom == other.bottom && self.rotation == other.rotation;
}

@end
