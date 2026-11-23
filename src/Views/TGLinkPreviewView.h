#import <UIKit/UIKit.h>

@class TGLinkPreviewPresentation;

@interface TGLinkPreviewView : UIView
@property (nonatomic, copy) NSString *url;
@property (nonatomic, copy) NSString *buttonTitleOverride;
@property (nonatomic, copy) void (^onOpen)(NSString *url);
@property (nonatomic, copy) void (^onInstantView)(NSString *url);
@property (nonatomic, copy) void (^onOpenMedia)(NSString *url);
+ (CGSize)sizeForPreview:(TGLinkPreviewPresentation *)preview
				   image:(UIImage *)image
				maxWidth:(CGFloat)maxWidth;
- (void)configureWithPreview:(TGLinkPreviewPresentation *)preview
					   image:(UIImage *)image
					outgoing:(BOOL)outgoing
					maxWidth:(CGFloat)maxWidth;
@end
