#import <UIKit/UIKit.h>

CGFloat TGTableRichFooterHeight(NSAttributedString *text, CGFloat width);

@interface TGTableRichFooterView : UIView

+ (instancetype)viewWithText:(NSAttributedString *)text
					   width:(CGFloat)width
						link:(void (^)(NSDictionary *link))link;

@end
