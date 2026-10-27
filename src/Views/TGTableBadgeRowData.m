#import "TGTableBadgeRowData.h"

#import "TGTableBadgeRowCell.h"

@implementation TGTableBadgeRowData

+ (instancetype)dataWithTitle:(NSString *)title badge:(NSString *)badge detail:(NSString *)detail destructive:(BOOL)destructive {
	TGTableBadgeRowData *data = [[self alloc] init];
	data->_title = [title copy];
	data->_badge = [badge copy];
	data->_detail = [detail copy];
	data->_destructive = destructive;
	return data;
}

- (Class)slotCellClass {
	return [TGTableBadgeRowCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGTableBadgeRowData class]])
		return NO;
	TGTableBadgeRowData *other = (TGTableBadgeRowData *)data;
	return (self.title == other.title || [self.title isEqualToString:other.title])
		&& (self.badge == other.badge || [self.badge isEqualToString:other.badge])
		&& (self.detail == other.detail || [self.detail isEqualToString:other.detail]) && self.destructive == other.destructive;
}

@end
