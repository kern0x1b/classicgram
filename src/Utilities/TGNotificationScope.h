#import <Foundation/Foundation.h>
#import "TDNotificationSettingsScope.h"

NS_ASSUME_NONNULL_BEGIN

NSArray *TGNotificationScopeKinds(void);
NSString *TGNotificationScopeName(TDNotificationSettingsScopeKind kind);
TDNotificationSettingsScope *_Nullable TGNotificationScopeObject(TDNotificationSettingsScopeKind kind);

NS_ASSUME_NONNULL_END
