#import "TGLoginRecoveryController.h"
#import "TGLoginSession.h"

// The password recovery code step, shown after Forgot succeeds.
@interface TGLoginRecoveryViewController : TGLoginRecoveryController

- (instancetype)initWithSession:(TGLoginSession *)session;

// Back: returns to the password step.
@property (nonatomic, copy) dispatch_block_t onBack;
// The code checked: the new-password steps come next.
@property (nonatomic, copy) dispatch_block_t onVerified;

@end
