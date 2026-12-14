#import "TGTopController.h"

UIWindow *TGMainWindow(void) {
	return [UIApplication sharedApplication].delegate.window;
}

UIViewController *TGTopPresentedController(void) {
	UIViewController *controller = TGMainWindow().rootViewController;
	while (controller.presentedViewController)
		controller = controller.presentedViewController;
	return controller;
}
