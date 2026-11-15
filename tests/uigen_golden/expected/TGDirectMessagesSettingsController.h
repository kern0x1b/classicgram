#import "TGTableScreenController.h"
#import "TGDirectMessagesSettingsBridge.h"

@interface TGDirectMessagesSettingsController : TGTableScreenController

@property (nonatomic, weak) id<TGDirectMessagesSettingsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGDirectMessagesSettingsBridge>)bridge;

@end
