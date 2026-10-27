#import "TGTableCallSummaryData.h"

#import "TGTableCallSummaryCell.h"

@implementation TGTableCallSummaryData

+ (instancetype)dataWithTitle:(NSString *)title status:(NSString *)status live:(BOOL)live {
	TGTableCallSummaryData *data = [[self alloc] init];
	data->_title = [title copy] ?: @"";
	data->_status = [status copy] ?: @"";
	data->_live = live;
	return data;
}

- (Class)slotCellClass {
	return [TGTableCallSummaryCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGTableCallSummaryData class]])
		return NO;
	TGTableCallSummaryData *other = (TGTableCallSummaryData *)data;
	return [self.title isEqualToString:other.title] && [self.status isEqualToString:other.status] && self.live == other.live;
}

@end
