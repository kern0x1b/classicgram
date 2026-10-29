#import <UIKit/UIKit.h>
#import "TGNotificationExceptionsScreenController.h"

extern NSString *const TGSettingsStoriesExceptionsScope;

@interface TGNotificationExceptionsViewController : TGNotificationExceptionsScreenController

- (instancetype)initWithScope:(NSString *)scope;

@end
