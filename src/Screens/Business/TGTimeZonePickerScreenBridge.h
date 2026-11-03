#import <Foundation/Foundation.h>
#import "TGTimeZonePickerBridge.h"

@interface TGTimeZonePickerScreenBridge : NSObject <TGTimeZonePickerBridge>

- (instancetype)initWithSelectedTimeZoneId:(NSString *)timeZoneId;

@end
