#import <UIKit/UIKit.h>

// Presents the country picker modally, in the login navigation style, and
// reports the picked country. Shared by the login steps that choose a country.
@interface TGLoginCountryPresenter : NSObject

+ (void)presentPickerFrom:(UIViewController *)presenter
              cancelTarget:(id)cancelTarget
              cancelAction:(SEL)cancelAction
                    onPick:(void (^)(NSString *name, NSString *flag, NSString *dialCode))onPick;

@end
