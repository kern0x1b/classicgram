#import "TGProxyViewController+Status.h"
#import "TGProxyViewControllerInternal.h"
#import "TGStrings.h"
#import "TGNetworkDerivation.h"
#import "TGSettingsService.h"
#import "TDLib.h"
#import "TGProxyHelpers.h"
#import "TGProxyViewController+Data.h"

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
