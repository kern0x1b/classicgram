#import <UIKit/UIKit.h>
#import "TGNotificationExceptionsController.h"
#import "TDNotificationSettingsScope.h"

@interface TGNotificationExceptionsViewController : TGNotificationExceptionsController

- (instancetype)initWithScope:(TDNotificationSettingsScopeKind)scope;
- (instancetype)initWithStories;

@end
