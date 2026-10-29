#import "TGPrivacyContactPickerScreenController.h"

typedef void (^TGPrivacyPickerBlock)(NSArray *userIds);

@interface TGPrivacyContactPickerViewController : TGPrivacyContactPickerScreenController
- (instancetype)initWithTitle:(NSString *)title
					 selected:(NSArray *)selected
				   completion:(TGPrivacyPickerBlock)completion;
@end
