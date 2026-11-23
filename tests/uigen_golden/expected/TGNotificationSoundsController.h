#import "TGTableScreenController.h"
#import "TGNotificationSoundsBridge.h"

@interface TGNotificationSoundsController : TGTableScreenController

@property (nonatomic, weak) id<TGNotificationSoundsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGNotificationSoundsBridge>)bridge;

@end
