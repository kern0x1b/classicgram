#import "TGTableScreenController.h"
#import "TGSearchCalendarBridge.h"

@interface TGSearchCalendarController : TGTableScreenController

@property (nonatomic, weak) id<TGSearchCalendarBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGSearchCalendarBridge>)bridge;

@end
