#import "TGTableStoryPreviewData.h"

@implementation TGTableStoryPreviewData

+ (instancetype)dataWithPreview:(UIImage *)preview {
	TGTableStoryPreviewData *data = [[self alloc] init];
	data->_preview = preview;
	return data;
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGTableStoryPreviewData class]])
		return NO;
	return self.preview == ((TGTableStoryPreviewData *)data).preview;
}

@end
