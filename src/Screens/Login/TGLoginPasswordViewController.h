#import "TGLoginPasswordController.h"
#import "TGLoginSession.h"

// The two-step password step. Forgot starts password recovery; the recovery
// steps are shown by the coordinator through onRecovery.
@interface TGLoginPasswordViewController : TGLoginPasswordController

- (instancetype)initWithSession:(TGLoginSession *)session;

// Back: logs out and leaves the step.
@property (nonatomic, copy) dispatch_block_t onBack;
// Forgot succeeded: the recovery code step comes next.
@property (nonatomic, copy) dispatch_block_t onRecovery;
// The account was deleted after a forgotten password; the step is left.
@property (nonatomic, copy) dispatch_block_t onAccountDeleted;

@end
