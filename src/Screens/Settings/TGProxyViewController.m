#import "TGProxyViewControllerInternal.h"
#import "TGNotificationCatalog.h"
#import "TGStrings.h"
#import "TGTheme.h"
#import "TGProxyService.h"
#import "TGActionSheet.h"
#import "TDLib.h"
#import "TGProxyHelpers.h"
#import "TGProxyViewController+Data.h"

NSString *TGProxyKindTitle(TDProxyTypeKind kind) {
	switch (kind) {
		case TDProxyTypeKindProxyTypeMtproto:
			return TGStr_SocksProxySetup_ProxyTelegram();
		case TDProxyTypeKindProxyTypeHttp:
			return TGStr_SocksProxySetup_ProxyHTTP();
		case TDProxyTypeKindProxyTypeSocks5:
			return TGStr_ChatSettings_ConnectionType_UseSocks5();
		case TDProxyTypeKindProxyTypeWeb:
		case TDProxyTypeKindUnknown:
			return TGStr_SocksProxySetup_ProxyUnsupported();
	}
}

@implementation TGProxyViewController

- (instancetype)init {
	TGProxyListBridge *list = [[TGProxyListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	_list = list;
	list.handler = self;
	self.proxies = [NSArray array];
	self.pings = [NSMutableDictionary dictionary];
	self.pingErrors = [NSMutableDictionary dictionary];
	self.pendingProxyId = 0;
	return self;
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
	self.pasteboardLink = TGProxyPasteboardLink();

	if (!self.broadcasting) {
		self.broadcasting = YES;
		__weak typeof(self) weakSelf = self;
		self.connectionStateObserverToken = [TGConnectionStateDidChange observeOnMainQueue:^(TGConnectionStateDidChangePayload *payload) {
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			[strongSelf refreshListModels];
		}];
		self.proxyListChangedObserverToken = [TGProxyListDidChange observeOnMainQueue:^{
			__strong typeof(weakSelf) strongSelf = weakSelf;
			if (!strongSelf)
				return;
			[strongSelf proxyListChanged];
		}];
		[TGProxyService beginBroadcastingConnectionState];
	}
	[self refreshListModels];
}

- (void)viewWillDisappear:(BOOL)animated {
	[super viewWillDisappear:animated];
	if (self.broadcasting) {
		self.broadcasting = NO;
		if (self.connectionStateObserverToken) {
			[[NSNotificationCenter defaultCenter] removeObserver:self.connectionStateObserverToken];
			self.connectionStateObserverToken = nil;
		}
		if (self.proxyListChangedObserverToken) {
			[[NSNotificationCenter defaultCenter] removeObserver:self.proxyListChangedObserverToken];
			self.proxyListChangedObserverToken = nil;
		}
		[TGProxyService endBroadcastingConnectionState];
	}
	if (self.currentActionSheet) {
		TGActionSheet *sheet = self.currentActionSheet;
		[sheet dismissWithClickedButtonIndex:sheet.cancelButtonIndex animated:NO];
		self.currentActionSheet = nil;
	}
}

- (void)dealloc {
	if (_broadcasting) {
		[[NSNotificationCenter defaultCenter] removeObserver:self];
		if (_connectionStateObserverToken)
			[[NSNotificationCenter defaultCenter] removeObserver:_connectionStateObserverToken];
		if (_proxyListChangedObserverToken)
			[[NSNotificationCenter defaultCenter] removeObserver:_proxyListChangedObserverToken];
		[TGProxyService endBroadcastingConnectionState];
	}
}

- (void)proxyListChanged {
	if (self.isViewLoaded && self.view.window)
		[self reload];
}

@end
