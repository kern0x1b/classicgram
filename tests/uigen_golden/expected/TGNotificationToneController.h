#import "TGTableScreenController.h"
#import "TGNotificationToneBridge.h"

@interface TGNotificationToneController : TGTableScreenController

@property (nonatomic, weak) id<TGNotificationToneBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGNotificationToneBridge>)bridge;

@end
