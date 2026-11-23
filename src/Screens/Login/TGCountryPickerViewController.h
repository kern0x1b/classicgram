#import "TGCountryPickerController.h"

@interface TGCountryPickerViewController : TGCountryPickerController
@property (nonatomic, copy) void (^onPick)(NSString *name, NSString *flag, NSString *dialCode);
@end
