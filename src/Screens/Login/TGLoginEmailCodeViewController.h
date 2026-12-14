#import "TGLoginEmailCodeController.h"
#import "TGLoginSession.h"

@interface TGLoginEmailCodeViewController : TGLoginEmailCodeController

- (instancetype)initWithSession:(TGLoginSession *)session pattern:(NSString *)pattern;

@property (nonatomic, copy) dispatch_block_t onBack;
@property (nonatomic, copy) dispatch_block_t onResetToEmail;

@end
