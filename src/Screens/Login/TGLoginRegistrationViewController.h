#import "TGLoginRegistrationController.h"
#import "TGLoginSession.h"

@interface TGLoginRegistrationViewController : TGLoginRegistrationController

- (instancetype)initWithSession:(TGLoginSession *)session;

@property (nonatomic, copy) dispatch_block_t onBack;

@end
