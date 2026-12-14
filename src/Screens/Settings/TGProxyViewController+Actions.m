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

@implementation TGProxyViewController (Actions)

- (void)enableProxy:(TDAddedProxy *)proxy {
	NSInteger proxyId = proxy.identifier;
	if (proxyId <= 0 || !TGProxyIsSupported(proxy))
		return;

	__weak typeof(self) weakSelf = self;
	[TGProxyService enableProxy:proxyId completion:^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error)
			TGProxyShowError(error);
		[strongSelf reload];
	}];
}

- (void)disable {
	__weak typeof(self) weakSelf = self;
	[TGProxyService disableProxyWithCompletion:^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error)
			TGProxyShowError(error);
		[strongSelf reload];
	}];
}

- (void)deleteProxy:(TDAddedProxy *)proxy {
	NSInteger proxyId = proxy.identifier;
	if (proxyId <= 0)
		return;

	__weak typeof(self) weakSelf = self;
	[TGProxyService removeProxy:proxyId completion:^(TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error) {
			TGProxyShowError(error);
			return;
		}
		[strongSelf.pings removeObjectForKey:@(proxyId)];
		[strongSelf.pingErrors removeObjectForKey:@(proxyId)];
		[strongSelf reload];
	}];
}

- (void)shareLinkForProxy:(TDAddedProxy *)proxy {
	[TGProxyService proxyLinkFor:proxy.proxy completion:^(NSString *link, TDError *error) {
		if (error) {
			TGProxyShowError(error);
			return;
		}
		if (!link.length)
			return;
		[UIPasteboard generalPasteboard].string = link;
		TGAlertView *alert = [TGAlertView alloc];
		alert = [alert initWithTitle:TGStr_Story_ToastLinkCopied()
							 message:link
							delegate:nil
				   cancelButtonTitle:TGStr_Common_OK()
				   otherButtonTitles:nil];
		[alert show];
	}];
}

@end
