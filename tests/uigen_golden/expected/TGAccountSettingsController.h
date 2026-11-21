#import "TGTableScreenController.h"
#import "TGAccountSettingsBridge.h"

@interface TGAccountSettingsController : TGTableScreenController

@property (nonatomic, weak) id<TGAccountSettingsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGAccountSettingsBridge>)bridge;

@end
