#import <UIKit/UIKit.h>
#import "TGTableScreenController.h"

@interface TGPrivacyViewController : TGTableScreenController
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
