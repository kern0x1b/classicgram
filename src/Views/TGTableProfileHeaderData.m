#import "TGTableProfileHeaderData.h"

#import "TGTableProfileHeaderCell.h"

@implementation TGTableProfileHeaderData

+ (instancetype)dataWithName:(NSString *)name status:(NSString *)status userId:(int64_t)userId {
	TGTableProfileHeaderData *data = [[self alloc] init];
	data->_name = [name copy] ?: @"";
	data->_status = [status copy] ?: @"";
	data->_userId = userId;
	return data;
}

- (Class)slotCellClass {
	return [TGTableProfileHeaderCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGTableProfileHeaderData class]])
		return NO;
	TGTableProfileHeaderData *other = (TGTableProfileHeaderData *)data;
	return self.userId == other.userId && [self.name isEqualToString:other.name] && [self.status isEqualToString:other.status];
}

@end
