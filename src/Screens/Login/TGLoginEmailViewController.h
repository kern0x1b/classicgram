#import "TGLoginEmailController.h"
#import "TGLoginSession.h"

// The email address step, shown when TDLib asks for an email address.
@interface TGLoginEmailViewController : TGLoginEmailController

- (instancetype)initWithSession:(TGLoginSession *)session;

// Back: returns to the phone step, without logging out, as the old step did.
@property (nonatomic, copy) dispatch_block_t onBack;
// The address was accepted and sent a code: the code step comes next.
@property (nonatomic, copy) dispatch_block_t onCodeRequested;

@end
