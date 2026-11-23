#import "TGTableScreenController.h"
#import "TGWebBrowserSettingsBridge.h"

@interface TGWebBrowserSettingsController : TGTableScreenController

@property (nonatomic, weak) id<TGWebBrowserSettingsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGWebBrowserSettingsBridge>)bridge;

@end
