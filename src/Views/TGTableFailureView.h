#import <UIKit/UIKit.h>

@interface TGTableFailureView : UIView

- (instancetype)initWithText:(NSString *)text retryTitle:(NSString *)retryTitle retry:(dispatch_block_t)retry;

@end
