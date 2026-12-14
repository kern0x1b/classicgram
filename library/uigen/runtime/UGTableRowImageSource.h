#import <UIKit/UIKit.h>

extern NSString *const UGTableRowImageSourceDidChangeNotification;

@protocol UGTableRowImageSource <NSObject>

- (UIImage *)rowImageForTitle:(NSString *)title;
- (CGFloat)rowImageHeight;
- (CGFloat)rowImageCornerRadius;

@optional
- (UIViewContentMode)rowImageContentMode;
- (void)rowImageDidEndDisplaying;

@end
