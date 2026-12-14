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

@implementation TGProxyViewController (Data)

- (void)loadModelsWithCompletion:(void (^)(NSArray *models, NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[TGProxyService proxiesWithCompletion:^(TDAddedProxies *list, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		if (error) {
			TGProxyShowError(error);
			completion([strongSelf proxyModels], nil);
			return;
		}
		strongSelf.proxies = list.proxies;
		completion([strongSelf proxyModels], nil);
		[strongSelf measurePings];
	}];
}

- (void)reload {
	__weak typeof(self) weakSelf = self;
	[self.bridge loadWithCompletion:^(NSError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		[strongSelf refreshScreen];
	}];
}

- (NSDictionary *)directModel {
	NSString *ping = [self pingTextForProxy:nil];
	NSMutableDictionary *model = [NSMutableDictionary dictionaryWithDictionary:@{
		@"identifier": @"proxy_none",
		@"title": TGStr_SocksProxySetup_TypeNone(),
		@"checked": @([self enabledProxy] == nil),
		@"removable": @NO,
		@"isDirect": @YES,
		@"isProxy": @NO}];
	if (ping.length)
		model[@"subtitle"] = ping;
	return model;
}

- (NSArray *)proxyModels {
	NSMutableArray *models = [NSMutableArray array];
	[models addObject:[self directModel]];
	NSInteger index = 0;
	for (TDAddedProxy *proxy in self.proxies) {
		NSString *kindTitle = TGProxyKindTitle(TGNetworkProxyKind(proxy.proxy.type));
		NSString *ping = [self pingTextForProxy:proxy];
		NSString *detail = ping.length
			? [NSString stringWithFormat:@"%@ - %@", kindTitle, ping]
			: kindTitle;
		[models addObject:@{@"identifier": [NSString stringWithFormat:@"proxy_%ld", (long)index],
			@"title": TGProxyServerLine(proxy),
			@"subtitle": detail,
			@"checked": @(proxy.isEnabled),
			@"removable": @YES,
			@"isDirect": @NO,
			@"isProxy": @YES,
			@"proxy": proxy}];
		index++;
	}
	return models;
}

- (void)refreshListModels {
	self.list.models = [self proxyModels];
	[self refreshScreen];
}

- (TDAddedProxy *)enabledProxy {
	for (TDAddedProxy *proxy in self.proxies)
		if (proxy.isEnabled)
			return proxy;
	return nil;
}

- (TDAddedProxy *)proxyWithId:(NSInteger)proxyId {
	if (proxyId <= 0)
		return nil;
	for (TDAddedProxy *proxy in self.proxies)
		if (proxy.identifier == proxyId)
			return proxy;
	return nil;
}

@end
