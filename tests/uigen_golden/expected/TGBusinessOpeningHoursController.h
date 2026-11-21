#import "TGTableScreenController.h"
#import "TGBusinessOpeningHoursBridge.h"

@interface TGBusinessOpeningHoursController : TGTableScreenController

@property (nonatomic, weak) id<TGBusinessOpeningHoursBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGBusinessOpeningHoursBridge>)bridge;

@end
