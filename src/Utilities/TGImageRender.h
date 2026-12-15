#import <UIKit/UIKit.h>

UIImage *TGRenderImage(CGSize size, BOOL opaque, CGFloat scale, void (^draw)(void));
UIImage *TGImageDrawnAtPointSize(UIImage *source, CGSize points);
