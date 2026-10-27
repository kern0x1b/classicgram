#import "TGNewGroupMemberData.h"
#import "TGNewGroupMemberRowCell.h"

@implementation TGNewGroupMemberData

+ (instancetype)dataWithTitle:(NSString *)title selected:(BOOL)selected {
	TGNewGroupMemberData *data = [[self alloc] init];
	data->_title = [title copy];
	data->_selected = selected;
	return data;
}

- (Class)slotCellClass {
	return [TGNewGroupMemberRowCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGNewGroupMemberData class]])
		return NO;
	TGNewGroupMemberData *other = (TGNewGroupMemberData *)data;
	return (self.title == other.title || [self.title isEqualToString:other.title]) && self.selected == other.selected;
}

@end
