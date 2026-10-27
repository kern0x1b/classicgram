#import <UIKit/UIKit.h>

extern const CGFloat TGNewContactHeaderHeight;

@interface TGNewContactHeaderView : UIView

@property (nonatomic, strong, readonly) UITextField *firstNameField;
@property (nonatomic, strong, readonly) UITextField *lastNameField;
@property (nonatomic, assign) BOOL showsPhoto;
@property (nonatomic, copy) dispatch_block_t photoTapped;
@property (nonatomic, copy) dispatch_block_t nameChanged;

- (void)setAvatarImage:(UIImage *)image;

@end
