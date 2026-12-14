#import "TGLoginNewPasswordController.h"
#import "TGLoginSession.h"

@interface TGLoginNewPasswordViewController : TGLoginNewPasswordController

- (instancetype)initWithSession:(TGLoginSession *)session step:(TGLoginStep)step;

@property (nonatomic, readonly) TGLoginStep step;

@property (nonatomic, copy) dispatch_block_t onBack;
@property (nonatomic, copy) dispatch_block_t onNext;

@end
