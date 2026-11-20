#import <UIKit/UIKit.h>
#import "TGPrivacyScreenController.h"
#import "TGBlockedUsersController.h"
#import "TGPrivacyRuleController.h"

@interface TGPrivacyViewController : TGPrivacyScreenController
@end

@interface TGBlockedUsersViewController : TGBlockedUsersController
@end

@interface TGPrivacyRuleViewController : TGPrivacyRuleController
- (instancetype)initWithSetting:(NSString *)setting;
@end

@interface TGPasscodeViewController : TGTableScreenController
@end

@interface TGTwoStepViewController : TGTableScreenController
@end
