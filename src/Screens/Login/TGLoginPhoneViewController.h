#import <UIKit/UIKit.h>
#import "TGLoginPhoneController.h"
#import "TGLoginSession.h"

// The phone step of the login, on the generated bridge. It pushes the number to
// TDLib through TGLoginService; the authorization state then moves the flow on.
@interface TGLoginPhoneViewController : TGLoginPhoneController

@property (nonatomic, assign) BOOL cancellable;
@property (nonatomic, copy) void (^onCancelled)(void);

- (instancetype)initWithSession:(TGLoginSession *)session;

@end
