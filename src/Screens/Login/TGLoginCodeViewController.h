#import "TGLoginCodeController.h"
#import "TGLoginSession.h"

// The login code step: the code the user typed comes from Telegram by SMS, a
// call, or another route. It is a generated grouped table; this controller runs
// it over the shared login session.
@interface TGLoginCodeViewController : TGLoginCodeController

- (instancetype)initWithSession:(TGLoginSession *)session;

// Leaves the code step for the phone step, after the account is logged out.
@property (nonatomic, copy) dispatch_block_t onBack;

@end
