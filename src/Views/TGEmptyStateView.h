#import <UIKit/UIKit.h>

@interface TGEmptyStateView : UIView

@property (nonatomic, strong, readonly) UIImageView *iconView;
@property (nonatomic, strong, readonly) UILabel *titleLabel;
@property (nonatomic, strong, readonly) UILabel *bodyLabel;
@property (nonatomic, strong, readonly) UIButton *actionButton;

- (void)centerInBounds:(CGRect)bounds width:(CGFloat)width;
- (void)setActionTitle:(NSString *)title handler:(dispatch_block_t)handler;

@end
