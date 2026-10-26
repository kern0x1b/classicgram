#import "TGTableScreenController.h"

@interface TGTimeZonePickerViewController : TGTableScreenController

@property (nonatomic, copy) NSString *selectedTimeZoneId;
@property (nonatomic, copy) void (^onPicked)(NSString *timeZoneId);

@end
