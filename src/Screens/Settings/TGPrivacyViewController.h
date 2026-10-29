#import <UIKit/UIKit.h>
#import "TGPrivacyScreenController.h"

@interface TGPrivacyViewController : TGPrivacyScreenController
@end

@interface TGBlockedUsersViewController : TGTableScreenController
@end

@interface TGPrivacyRuleViewController : TGTableScreenController
- (instancetype)initWithSetting:(NSString *)setting;
@end

@interface TGPasscodeViewController : TGTableScreenController
@end

@interface TGTwoStepViewController : TGTableScreenController
@end
