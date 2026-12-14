#import "TGInstantViewBlockData.h"

#import "TGInstantViewItem.h"

@implementation TGInstantViewBlockData

+ (instancetype)dataWithView:(TGInstantViewItem *)view
					   photo:(UIImage *)photo
					  source:(TDPageBlock *)source
				  linkAction:(void (^)(NSDictionary *link))linkAction {
	TGInstantViewBlockData *data = [[self alloc] init];
	data->_view = view;
	data->_photo = photo;
	data->_source = source;
	data->_linkAction = [linkAction copy];
	return data;
}

- (Class)slotCellClass {
	return self.view.cellClass;
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGInstantViewBlockData class]])
		return NO;
	TGInstantViewBlockData *other = (TGInstantViewBlockData *)data;
	return self.view == other.view && self.photo == other.photo && self.source == other.source;
}

@end
