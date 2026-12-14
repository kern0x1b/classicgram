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

@implementation TGProxyViewController (Status)

- (NSString *)statusText {
	NSString *title = [TGSettingsService connectionStateTitle];
	if (title.length)
		return title;
	return TGStr_SocksProxySetup_ProxyStatusConnected();
}

- (NSString *)statusDetail {
	TDAddedProxy *enabled = [self enabledProxy];
	if (!enabled)
		return TGStr_SocksProxySetup_DirectConnection();
	return [NSString stringWithFormat:@"%@ - %@",
		TGProxyKindTitle(TGNetworkProxyKind(enabled.proxy.type)), TGProxyServerLine(enabled)];
}

- (NSString *)proxiesFooter {
	if (!self.loaded)
		return TGStr_Channel_NotificationLoading();
	if (!self.proxies.count)
		return TGStr_SocksProxySetup_NoProxiesFooter();
	return TGStr_SocksProxySetup_ProxiesListFooter();
}

- (BOOL)hasPasteboardLink {
	return self.pasteboardLink.length > 0;
}

@end
