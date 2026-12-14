#import <UIKit/UIKit.h>
#import "TGLoginPhoneController.h"
#import "TGLoginSession.h"

@interface TGLoginPhoneViewController : TGLoginPhoneController

@property (nonatomic, assign) BOOL cancellable;
@property (nonatomic, copy) void (^onCancelled)(void);

- (instancetype)initWithSession:(TGLoginSession *)session;

@end
