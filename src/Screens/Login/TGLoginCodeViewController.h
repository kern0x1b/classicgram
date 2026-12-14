#import "TGLoginCodeController.h"
#import "TGLoginSession.h"

@interface TGLoginCodeViewController : TGLoginCodeController

- (instancetype)initWithSession:(TGLoginSession *)session;

@property (nonatomic, copy) dispatch_block_t onBack;

@end
