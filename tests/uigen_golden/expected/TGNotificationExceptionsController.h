#import "TGTableScreenController.h"
#import "TGNotificationExceptionsBridge.h"

@interface TGNotificationExceptionsController : TGTableScreenController

@property (nonatomic, weak) id<TGNotificationExceptionsBridge> bridge;

- (instancetype)init;
- (instancetype)initWithBridge:(id<TGNotificationExceptionsBridge>)bridge;

@end
