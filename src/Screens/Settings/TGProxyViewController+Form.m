#import "TGProxyViewController.h"
#import "TGNotificationCatalog.h"
#import "TGProxyListBridge.h"
#import "TGProxyFields.h"
#import "TGProxyEditController.h"
#import "TGProxyEditListBridge.h"
#import "TGProxyEditFields.h"
#import "TGFriendlyError.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Network.h"
#import "TGProxyService.h"
#import "TGSettingsService.h"
#import "TGTheme.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGQRViewController.h"
#import "TGProxyLinkInText.h"
#import "TDLib.h"
#import "TGNetworkDerivation.h"
#import "TGProxyViewControllerInternal.h"
#import "TGProxyEditViewController.h"

@implementation TGProxyViewController (Form)

- (void)presentFormForProxy:(TDAddedProxy *)proxy {
	[self presentFormForProxy:proxy withLink:nil];
}

- (void)presentFormForProxy:(TDAddedProxy *)proxy withLink:(NSString *)link {
	if (proxy && !TGProxyIsSupported(proxy))
		return;
	TGProxyEditViewController *form = [[TGProxyEditViewController alloc] init];
	form.existing = proxy;
	form.initialLink = link;
	__weak typeof(self) weakSelf = self;
	form.onSaved = ^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		[strongSelf reload];
	};
	[self.navigationController pushViewController:form animated:YES];
}

+ (void)presentFormForProxyLink:(NSString *)link inNavigationController:(UINavigationController *)navigationController {
	TGProxyEditViewController *form = [[TGProxyEditViewController alloc] init];
	form.initialLink = link;
	[navigationController pushViewController:form animated:YES];
}

@end
