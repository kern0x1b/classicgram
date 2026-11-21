#import <UIKit/UIKit.h>
#import "TGPrivacyController.h"
#import "TGBlockedUsersController.h"
#import "TGPrivacyRuleController.h"
#import "TGTwoStepViewController.h"
#import "TGPasscodeController.h"

@interface TGPrivacyViewController : TGPrivacyController
@end

@interface TGBlockedUsersViewController : TGBlockedUsersController
@end

@interface TGPrivacyRuleViewController : TGPrivacyRuleController
- (instancetype)initWithSetting:(NSString *)setting;
@end

@interface TGPasscodeViewController : TGPasscodeController
@end
