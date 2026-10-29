#import "TGCountryPickerScreenController.h"

@interface TGCountryPickerViewController : TGCountryPickerScreenController
@property (nonatomic, copy) void (^onPick)(NSString *name, NSString *flag, NSString *dialCode);
@end
