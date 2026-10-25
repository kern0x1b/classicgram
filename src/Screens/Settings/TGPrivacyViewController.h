#import <UIKit/UIKit.h>
#import "TGTableScreenController.h"

@interface TGPrivacyViewController : UITableViewController
@end

@interface TGBlockedUsersViewController : UITableViewController
@end

@interface TGPrivacyRuleViewController : UITableViewController
- (instancetype)initWithSetting:(NSString *)setting;
@end

@interface TGPasscodeViewController : TGTableScreenController
@end

@interface TGTwoStepViewController : UITableViewController
@end
