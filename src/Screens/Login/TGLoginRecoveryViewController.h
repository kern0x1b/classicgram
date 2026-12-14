#import "TGLoginRecoveryController.h"
#import "TGLoginSession.h"

@interface TGLoginRecoveryViewController : TGLoginRecoveryController

- (instancetype)initWithSession:(TGLoginSession *)session;

@property (nonatomic, copy) dispatch_block_t onBack;
@property (nonatomic, copy) dispatch_block_t onVerified;

@end
