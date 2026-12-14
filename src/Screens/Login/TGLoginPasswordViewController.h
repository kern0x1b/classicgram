#import "TGLoginPasswordController.h"
#import "TGLoginSession.h"

@interface TGLoginPasswordViewController : TGLoginPasswordController

- (instancetype)initWithSession:(TGLoginSession *)session;

@property (nonatomic, copy) dispatch_block_t onBack;
@property (nonatomic, copy) dispatch_block_t onRecovery;
@property (nonatomic, copy) dispatch_block_t onAccountDeleted;

@end
