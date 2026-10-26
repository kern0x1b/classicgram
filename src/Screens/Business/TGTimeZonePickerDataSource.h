#import <Foundation/Foundation.h>
#import "TGTimeZonePickerScreen.h"

@interface TGTimeZonePickerDataSource : NSObject <TGTimeZonePickerScreenSource>

@property (nonatomic, copy) NSArray *timeZoneIds;
@property (nonatomic, copy) NSString *selectedTimeZoneId;
@property (nonatomic, copy) void (^onPick)(NSString *timeZoneId);

@end
