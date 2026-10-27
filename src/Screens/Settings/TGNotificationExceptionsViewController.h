#import <UIKit/UIKit.h>
#import "TGTableScreenController.h"

extern NSString *const TGSettingsStoriesExceptionsScope;

@interface TGNotificationExceptionsViewController : TGTableScreenController

- (instancetype)initWithScope:(NSString *)scope;

@end
