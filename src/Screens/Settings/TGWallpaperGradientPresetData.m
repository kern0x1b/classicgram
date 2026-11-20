#import "TGWallpaperGradientPresetData.h"
#import "TGWallpaperGradientPresetCell.h"

@implementation TGWallpaperGradientPresetData

+ (instancetype)dataWithTitle:(NSString *)title top:(NSInteger)top bottom:(NSInteger)bottom chosen:(BOOL)chosen {
	TGWallpaperGradientPresetData *data = [[self alloc] init];
	data->_title = [title copy];
	data->_top = top;
	data->_bottom = bottom;
	data->_chosen = chosen;
	return data;
}

@end

@implementation TGWallpaperGradientPresetData (TGTableSlot)

- (Class)slotCellClass {
	return [TGWallpaperGradientPresetCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGWallpaperGradientPresetData class]])
		return NO;
	TGWallpaperGradientPresetData *other = (TGWallpaperGradientPresetData *)data;
	return (self.title == other.title || [self.title isEqualToString:other.title])
		&& self.top == other.top && self.bottom == other.bottom && self.chosen == other.chosen;
}

@end
