#import "TGTableScreenController.h"
#import "TGNotificationsBridge.h"

@interface TGNotificationsController : TGTableScreenController

@property (nonatomic, weak) id<TGNotificationsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGNotificationsBridge>)bridge;

@end
