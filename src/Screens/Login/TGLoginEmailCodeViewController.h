#import "TGLoginEmailCodeController.h"
#import "TGLoginSession.h"

// The email code step, shown after an email address is accepted. Its resend item
// goes back to the email step when TDLib allows the address to be reset.
@interface TGLoginEmailCodeViewController : TGLoginEmailCodeController

- (instancetype)initWithSession:(TGLoginSession *)session pattern:(NSString *)pattern;

// Back: returns to the email step.
@property (nonatomic, copy) dispatch_block_t onBack;
// The reset was accepted: the email step comes next.
@property (nonatomic, copy) dispatch_block_t onResetToEmail;

@end
