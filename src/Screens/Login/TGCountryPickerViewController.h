#import "TGTableScreenController.h"

@interface TGCountryPickerViewController : TGTableScreenController
@property (nonatomic, copy) void (^onPick)(NSString *name, NSString *flag, NSString *dialCode);
@end
