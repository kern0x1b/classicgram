#import "TGTableInlineResultData.h"
#import "TGTableInlineResultCell.h"
#import "TGInlineResultItem.h"

@implementation TGTableInlineResultData

+ (instancetype)dataWithResult:(TGInlineResultItem *)result {
	TGTableInlineResultData *data = [[self alloc] init];
	data->_result = result;
	return data;
}

- (Class)slotCellClass {
	return [TGTableInlineResultCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGTableInlineResultData class]])
		return NO;
	NSString *identifier = self.result.identifier;
	return [identifier isEqualToString:((TGTableInlineResultData *)data).result.identifier];
}

@end
