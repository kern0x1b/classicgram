#import <UIKit/UIKit.h>

@interface TGLoginCountryPresenter : NSObject

+ (void)presentPickerFrom:(UIViewController *)presenter
              anchorRect:(CGRect)anchorRect
              anchorView:(UIView *)anchorView
              cancelTarget:(id)cancelTarget
              cancelAction:(SEL)cancelAction
                    onPick:(void (^)(NSString *name, NSString *flag, NSString *dialCode))onPick;

@end
