#import "TGTableQRCodeData.h"

#import "TGTableQRCodeCell.h"

@implementation TGTableQRCodeData

+ (instancetype)dataWithText:(NSString *)text {
	TGTableQRCodeData *data = [[self alloc] init];
	data->_text = [text copy];
	return data;
}

- (Class)slotCellClass {
	return [TGTableQRCodeCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGTableQRCodeData class]])
		return NO;
	NSString *other = ((TGTableQRCodeData *)data).text;
	return self.text == other || [self.text isEqualToString:other];
}

@end
