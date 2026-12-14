#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface TGPasscodeKeyButton : UIButton
@property (nonatomic, copy) NSString *digit;
@property (nonatomic, copy) NSString *letters;
- (void)refreshArt;
@end

NS_ASSUME_NONNULL_END
