#import "TGAvatarPickerField.h"

static BOOL TGAvatarPickerFieldSameText(NSString *left, NSString *right) {
	return left == right || [left isEqualToString:right];
}

@implementation TGAvatarPickerField

+ (instancetype)fieldWithIdentifier:(NSString *)identifier {
	TGAvatarPickerField *field = [[self alloc] init];
	field->_identifier = [identifier copy];
	field.maxLength = -1;
	return field;
}

- (BOOL)isEqual:(id)object {
	if (object == self)
		return YES;
	if (![object isKindOfClass:[TGAvatarPickerField class]])
		return NO;
	TGAvatarPickerField *other = object;
	return self.returnKey == other.returnKey && self.maxLength == other.maxLength
		&& TGAvatarPickerFieldSameText(self.identifier, other.identifier) && TGAvatarPickerFieldSameText(self.value, other.value)
		&& TGAvatarPickerFieldSameText(self.placeholder, other.placeholder);
}

- (NSUInteger)hash {
	return self.identifier.hash;
}

@end
