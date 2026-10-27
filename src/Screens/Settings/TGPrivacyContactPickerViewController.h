#import "TGTableScreenController.h"

typedef void (^TGPrivacyPickerBlock)(NSArray *userIds);

@interface TGPrivacyContactPickerViewController : TGTableScreenController
- (instancetype)initWithTitle:(NSString *)title
					 selected:(NSArray *)selected
				   completion:(TGPrivacyPickerBlock)completion;
@end
