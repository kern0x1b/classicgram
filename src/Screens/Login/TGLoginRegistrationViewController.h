#import "TGLoginRegistrationController.h"
#import "TGLoginSession.h"

// The registration step, shown when TDLib asks for the user's first and last name.
@interface TGLoginRegistrationViewController : TGLoginRegistrationController

- (instancetype)initWithSession:(TGLoginSession *)session;

// Back, or declining the terms: logs out and returns to the phone step, as the old step did.
@property (nonatomic, copy) dispatch_block_t onBack;

@end
