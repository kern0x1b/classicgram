#import "TGPrivacyContactPickerData.h"

@implementation TGPrivacyContactPickerData

+ (instancetype)dataWithTitle:(NSString *)title chosen:(BOOL)chosen {
	TGPrivacyContactPickerData *data = [[self alloc] init];
	data->_title = [title copy];
	data->_chosen = chosen;
	return data;
}

@end
