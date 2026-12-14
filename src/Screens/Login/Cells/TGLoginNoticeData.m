#import "TGLoginNoticeData.h"
#import "TGLoginNoticeCell.h"

static BOOL TGLoginNoticeTextsEqual(NSString *first, NSString *second) {
	return first == second || [first isEqualToString:second];
}

@implementation TGLoginNoticeData

+ (instancetype)dataWithText:(NSString *)text {
	TGLoginNoticeData *data = [[self alloc] init];
	data->_text = [text copy];
	return data;
}

- (Class)slotCellClass {
	return [TGLoginNoticeCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGLoginNoticeData class]])
		return NO;
	return TGLoginNoticeTextsEqual(self.text, ((TGLoginNoticeData *)data).text);
}

@end
