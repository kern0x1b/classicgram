#import "TGPrivacyContactPickerController.h"

typedef void (^TGPrivacyPickerBlock)(NSArray *userIds);

@interface TGPrivacyContactPickerViewController : TGPrivacyContactPickerController
- (instancetype)initWithTitle:(NSString *)title
					 selected:(NSArray *)selected
				   completion:(TGPrivacyPickerBlock)completion;
@end
