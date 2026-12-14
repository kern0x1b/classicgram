#import "TGLoginEmailController.h"
#import "TGLoginSession.h"

@interface TGLoginEmailViewController : TGLoginEmailController

- (instancetype)initWithSession:(TGLoginSession *)session;

@property (nonatomic, copy) dispatch_block_t onBack;
@property (nonatomic, copy) dispatch_block_t onCodeRequested;

@end
