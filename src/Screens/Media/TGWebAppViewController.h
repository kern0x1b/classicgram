#import <UIKit/UIKit.h>

@class TDThemeParameters;

@interface TGWebAppViewController : UIViewController <UIWebViewDelegate>

+ (TDThemeParameters *)themeParameters;
+ (void)presentURLString:(NSString *)urlString
				launchId:(int64_t)launchId
	  fromViewController:(UIViewController *)presenter
		openTelegramLink:(void (^)(NSString *urlString))openTelegramLink;

@end
