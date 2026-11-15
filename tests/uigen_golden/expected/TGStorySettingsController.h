#import "TGTableScreenController.h"
#import "TGStorySettingsBridge.h"

@interface TGStorySettingsController : TGTableScreenController

@property (nonatomic, weak) id<TGStorySettingsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGStorySettingsBridge>)bridge;

@end
