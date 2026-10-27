#import "TGSavedMessagesTagData.h"
#import "TGSavedMessagesTagCell.h"

@implementation TGSavedMessagesTagData

+ (instancetype)dataWithGlyph:(NSString *)glyph
				   glyphImage:(UIImage *)glyphImage
						title:(NSString *)title
					 subtitle:(NSString *)subtitle
						badge:(NSString *)badge {
	TGSavedMessagesTagData *data = [[self alloc] init];
	data->_glyph = [glyph copy];
	data->_glyphImage = glyphImage;
	data->_title = [title copy];
	data->_subtitle = [subtitle copy];
	data->_badge = [badge copy];
	return data;
}

- (Class)slotCellClass {
	return [TGSavedMessagesTagCell class];
}

- (BOOL)isEqualToSlotData:(id<TGTableSlotData>)data {
	if (![data isKindOfClass:[TGSavedMessagesTagData class]])
		return NO;
	TGSavedMessagesTagData *other = (TGSavedMessagesTagData *)data;
	return [self.glyph isEqualToString:other.glyph] && self.glyphImage == other.glyphImage &&
		[self.title isEqualToString:other.title] && [self.subtitle isEqualToString:other.subtitle] &&
		[self.badge isEqualToString:other.badge];
}

@end
