#import "TGTableScreenController.h"
#import "TGTimeZonePickerBridge.h"

@interface TGTimeZonePickerController : TGTableScreenController

@property (nonatomic, copy) void (^onPick)(id<TGTimeZonePickerItem> item);

@property (nonatomic, weak) id<TGTimeZonePickerBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGTimeZonePickerBridge>)bridge;

@end
