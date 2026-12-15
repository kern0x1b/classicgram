#import "TGLoginCountryPresenter.h"
#import "TGCountryPickerViewController.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGHexColour.h"
#import "TGTheme.h"
#import "UIViewController+TGListPopover.h"

@implementation TGLoginCountryPresenter

+ (void)presentPickerFrom:(UIViewController *)presenter
              anchorRect:(CGRect)anchorRect
              anchorView:(UIView *)anchorView
              cancelTarget:(id)cancelTarget
              cancelAction:(SEL)cancelAction
                    onPick:(void (^)(NSString *name, NSString *flag, NSString *dialCode))onPick {
	TGCountryPickerViewController *picker = [[TGCountryPickerViewController alloc] init];
	picker.title = TGStr_Login_SelectCountry_Title();
	picker.onPick = onPick;

	UINavigationController *navigationController = [[UINavigationController alloc] initWithRootViewController:picker];
	UINavigationBar *bar = navigationController.navigationBar;
	bar.barStyle = UIBarStyleBlackOpaque;
	UIImage *header = [UIImage imageNamed:@"LoginHeader.png"];
	if (header != nil)
		[bar setBackgroundImage:header forBarMetrics:UIBarMetricsDefault];
	bar.titleTextAttributes = @{UITextAttributeTextColor : [UIColor whiteColor],
		UITextAttributeTextShadowColor : TGColourFromHex(0x25272b),
		UITextAttributeTextShadowOffset : [NSValue valueWithUIOffset:UIOffsetMake(0, 1)]};

	UIBarButtonItem *cancel = [[UIBarButtonItem alloc] initWithTitle:TGStr_Common_Cancel()
															   style:UIBarButtonItemStylePlain
															  target:cancelTarget
															  action:cancelAction];
	picker.navigationItem.leftBarButtonItem = cancel;

	[presenter tg_presentListController:navigationController fromRect:anchorRect inView:anchorView];
}

@end
