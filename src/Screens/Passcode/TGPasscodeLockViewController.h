#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface TGPasscodeLockViewController : UIViewController <UITextFieldDelegate>
@property (nonatomic, copy) BOOL (^verify)(NSString *passcode);
@property (nonatomic, copy) NSTimeInterval (^lockoutRemaining)(void);
@property (nonatomic, copy) dispatch_block_t onUnlock;
@property (nonatomic, assign) BOOL simple;
- (void)reset;
@end

NS_ASSUME_NONNULL_END
