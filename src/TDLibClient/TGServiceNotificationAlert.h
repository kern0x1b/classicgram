#import <Foundation/Foundation.h>

@class TDUpdateServiceNotification;

extern NSString *const TGServiceNotificationTextKey;
extern NSString *const TGServiceNotificationNeedsLogOutKey;

NSDictionary *TGServiceNotificationAlert(TDUpdateServiceNotification *_Nullable update);
