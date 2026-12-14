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

@implementation TGProxyViewController (Pings)

- (void)measurePings {
	if (self.pinging)
		return;
	self.pinging = YES;

	__weak typeof(self) weakSelf = self;
	[TGProxyService pingProxy:nil completion:^(TDSeconds *seconds, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.directPing = seconds;
		strongSelf.directPingError = error;
		[strongSelf refreshListModels];
	}];

	if (!self.proxies.count) {
		self.pinging = NO;
		return;
	}

	__block NSUInteger remaining = self.proxies.count;
	for (TDAddedProxy *added in self.proxies) {
		NSNumber *proxyId = @(added.identifier);
		[TGProxyService pingProxy:added.proxy completion:^(TDSeconds *seconds, TDError *error) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			if (seconds)
				strongSelf.pings[proxyId] = seconds;
			if (error)
				strongSelf.pingErrors[proxyId] = error;
			remaining--;
			if (remaining != 0)
				return;
			strongSelf.pinging = NO;
			[strongSelf refreshListModels];
		}];
	}
}

- (NSString *)pingTextForProxy:(TDAddedProxy *)proxy {
	NSNumber *key = proxy ? @(proxy.identifier) : nil;
	TDSeconds *seconds = proxy ? self.pings[key] : self.directPing;
	TDError *error = proxy ? self.pingErrors[key] : self.directPingError;
	if (error)
		return TGStr_SocksProxySetup_ProxyStatusUnavailable();
	if (!seconds)
		return self.pinging ? TGStr_SocksProxySetup_ProxyStatusChecking() : nil;
	return TGStr_SocksProxySetup_ProxyStatusPing([@((int)(seconds.seconds * 1000.0 + 0.5)) stringValue]);
}

@end
