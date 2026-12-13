#import "TGLoginNewPasswordController.h"
#import "TGLoginSession.h"

// One of the three steps that set a new password after recovery: the password,
// its confirmation, and the optional hint. The step says which it is.
@interface TGLoginNewPasswordViewController : TGLoginNewPasswordController

- (instancetype)initWithSession:(TGLoginSession *)session step:(TGLoginStep)step;

@property (nonatomic, readonly) TGLoginStep step;

// Back: leaves this step for the one before it.
@property (nonatomic, copy) dispatch_block_t onBack;
// Next on the password or confirmation: the coordinator shows the next step.
@property (nonatomic, copy) dispatch_block_t onNext;

@end
