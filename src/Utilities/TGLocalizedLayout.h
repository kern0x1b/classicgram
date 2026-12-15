#import <UIKit/UIKit.h>

NSTextAlignment TGLocalizedLeadingTextAlignment(void);

UIImage *TGLocalizedDirectionalStretchableImage(UIImage *image, NSInteger leftCapWidth);

UIImage *TGLocalizedDirectionalImage(UIImage *image);

CGRect TGLocalizedMirroredRect(CGRect rect, CGFloat containerWidth);

void TGApplyRTLHeaderMirroring(UIView *headerOrFooterView);
