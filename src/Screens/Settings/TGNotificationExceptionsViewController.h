#import <UIKit/UIKit.h>
#import "TGNotificationExceptionsController.h"

extern NSString *const TGSettingsStoriesExceptionsScope;

@interface TGNotificationExceptionsViewController : TGNotificationExceptionsController

- (instancetype)initWithScope:(NSString *)scope;

@end
