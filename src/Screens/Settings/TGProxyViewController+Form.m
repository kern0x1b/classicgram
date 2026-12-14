#import "TGProxyViewController+Form.h"
#import "TGProxyViewControllerInternal.h"
#import "TDLib.h"
#import "TGProxyHelpers.h"
#import "TGProxyViewController+Data.h"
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
