#import "TGMessageInfoRatingData.h"
#import "TGMessageInfoRatingCell.h"

@implementation TGMessageInfoRatingData

+ (instancetype)dataWithTitle:(NSString *)title good:(dispatch_block_t)good bad:(dispatch_block_t)bad {
	TGMessageInfoRatingData *data = [[self alloc] init];
	data->_title = [title copy];
	data->_good = [good copy];
	data->_bad = [bad copy];
	return data;
}

+ (instancetype)dataWithTitle:(NSString *)title changed:(void (^)(NSInteger value))changed {
	return [self dataWithTitle:title
						 good:^{ changed(1); }
						  bad:^{ changed(0); }];
}

- (Class)slotCellClass {
	return [TGMessageInfoRatingCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGMessageInfoRatingData class]])
		return NO;
	return [self.title isEqualToString:((TGMessageInfoRatingData *)data).title];
}

@end
