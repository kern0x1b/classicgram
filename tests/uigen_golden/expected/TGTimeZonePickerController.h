#import "TGTableScreenController.h"
#import "TGTimeZonePickerBridge.h"

@interface TGTimeZonePickerController : TGTableScreenController

@property (nonatomic, copy) void (^onPick)(id<TGTimeZonePickerItem> item);

- (instancetype)initWithBridge:(id<TGTimeZonePickerBridge>)bridge;

@end
