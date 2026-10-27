#import "TGTableFingerprintData.h"

#import "TGTableFingerprintCell.h"

static BOOL TGTableFingerprintTextsEqual(NSString *first, NSString *second) {
	return first == second || [first isEqualToString:second];
}

@implementation TGTableFingerprintData

+ (instancetype)dataWithImage:(UIImage *)image caption:(NSString *)caption fingerprint:(NSString *)fingerprint {
	TGTableFingerprintData *data = [[self alloc] init];
	data->_image = image;
	data->_caption = [caption copy];
	data->_fingerprint = [fingerprint copy];
	return data;
}

- (Class)slotCellClass {
	return [TGTableFingerprintCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGTableFingerprintData class]])
		return NO;
	TGTableFingerprintData *other = (TGTableFingerprintData *)data;
	return self.image == other.image
		&& TGTableFingerprintTextsEqual(self.caption, other.caption)
		&& TGTableFingerprintTextsEqual(self.fingerprint, other.fingerprint);
}

@end
