#import "TGProxyViewController.h"
#import "TGNotificationCatalog.h"
#import "TGProxyListBridge.h"
#import "TGProxyModels.h"
#import "TGProxyFields.h"
#import "TGProxyEditController.h"
#import "TGProxyEditListBridge.h"
#import "TGProxyEditModels.h"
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

NSString *TGProxyKindTitle(NSString *type) {
	if ([type isEqualToString:@"mtproto"])
		return TGStr_SocksProxySetup_ProxyTelegram();
	if ([type isEqualToString:@"http"])
		return TGStr_SocksProxySetup_ProxyHTTP();
	if ([type isEqualToString:@"socks5"])
		return TGStr_ChatSettings_ConnectionType_UseSocks5();
	return TGStr_SocksProxySetup_ProxyUnsupported();
}

static BOOL TGProxyIsSupported(TDAddedProxy *proxy) {
	return ![TGNetworkProxyKind(proxy.proxy.type) isEqualToString:@"unsupported"];
}

static NSString *TGProxyPasteboardLink(void) {
	UIPasteboard *board = [UIPasteboard generalPasteboard];
	NSString *link = TGProxyLinkInText(board.string);
	if (link)
		return link;
	for (NSURL *url in board.URLs) {
		if (![url isKindOfClass:[NSURL class]])
			continue;
		link = TGProxyLinkInText([url absoluteString]);
		if (link)
			return link;
	}
	return nil;
}

static NSString *TGProxyServerLine(TDAddedProxy *added) {
	NSString *server = added.proxy.server;
	NSInteger port = added.proxy.port;
	if (!server.length)
		return TGStr_SocksProxySetup_UnnamedProxy();
	if (port <= 0)
		return server;
	return [NSString stringWithFormat:@"%@:%d", server, (int)port];
}

static void TGProxyShowError(TDError *error) {
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:TGStr_SocksProxySetup_Title()
						 message:TGFriendlyErrorText(error.message, TGStr_Login_UnknownError())
						delegate:nil
			   cancelButtonTitle:TGStr_Common_OK()
			   otherButtonTitles:nil];
	[alert show];
}

#pragma mark - the add / edit form

@interface TGProxyEditViewController : TGProxyEditController
@property (nonatomic, strong) TDAddedProxy *existing;
@property (nonatomic, copy) void (^onSaved)(void);
@property (nonatomic, strong) NSString *initialLink;
@end

@interface TGProxyEditViewController () <TGProxyEditListHandler>
@property (nonatomic, strong) TGProxyEditListBridge *list;
@property (nonatomic, strong) NSString *type;
@property (nonatomic, strong) NSString *server;
@property (nonatomic, strong) NSString *port;
@property (nonatomic, strong) NSString *secret;
@property (nonatomic, strong) NSString *username;
@property (nonatomic, strong) NSString *password;
@property (nonatomic, strong) NSString *pasteboardLink;
@property (nonatomic, strong) NSString *focusIdentifier;
@property (nonatomic, assign) BOOL saving;
@property (nonatomic, assign) BOOL parsingLink;
@property (nonatomic, copy) NSString *errorText;
@end

@implementation TGProxyEditViewController

- (instancetype)init {
	TGProxyEditListBridge *list = [[TGProxyEditListBridge alloc] init];
	self = [super initWithBridge:list];
	if (!self)
		return nil;
	self.list = list;
	list.handler = self;
	self.type = @"mtproto";
	return self;
}

- (void)viewDidLoad {
	[self applyProxyValues:self.existing.proxy];
	[super viewDidLoad];
	if (self.initialLink.length)
		[self applyLink:self.initialLink announce:NO];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	if (self.existing)
		return;
	NSString *link = TGProxyPasteboardLink();
	if (![link isEqualToString:self.pasteboardLink]) {
		self.pasteboardLink = link;
		[self reloadModelsAndRefresh];
	}
}

#pragma mark - screen source

- (NSString *)screenTitle {
	return self.existing ? TGStr_SocksProxySetup_AddProxyTitle() : TGStr_SocksProxySetup_AddProxy();
}

- (BOOL)canSave {
	return !self.saving;
}

- (BOOL)showsPasteRow {
	return !self.existing && self.pasteboardLink.length > 0;
}

- (BOOL)fieldsFailed {
	return self.errorText.length > 0;
}

- (NSString *)fieldsFooter {
	if (self.errorText.length)
		return self.errorText;
	if ([self isMtproto])
		return TGStr_SocksProxySetup_MTProtoFormFooter();
	return TGStr_SocksProxySetup_Socks5FormFooter();
}

- (BOOL)isMtproto {
	return [self.type isEqualToString:@"mtproto"];
}

- (NSArray *)typeModels {
	return @[
		@{@"identifier": @"type_mtproto", @"title": TGStr_SocksProxySetup_ProxyTelegram(),
			@"detail": @"", @"checked": @([self isMtproto])},
		@{@"identifier": @"type_socks5", @"title": TGStr_ChatSettings_ConnectionType_UseSocks5(),
			@"detail": @"", @"checked": @(![self isMtproto])},
	];
}

- (NSDictionary *)fieldModelWithIdentifier:(NSString *)identifier
									  text:(NSString *)text
							   placeholder:(NSString *)placeholder
								   numeric:(BOOL)numeric
									secure:(BOOL)secure
								   focused:(BOOL)focused {
	return @{@"identifier": identifier, @"value": (text ?: @""), @"placeholder": placeholder,
		@"numeric": @(numeric), @"secure": @(secure), @"focused": @(focused)};
}

- (NSArray *)fieldModels {
	BOOL serverFocused = (!self.existing && !self.server.length) || [self.focusIdentifier isEqualToString:@"server"];
	NSMutableArray *models = [NSMutableArray array];
	[models addObject:[self fieldModelWithIdentifier:@"server" text:self.server
		placeholder:TGStr_SocksProxySetup_Hostname() numeric:NO secure:NO focused:serverFocused]];
	[models addObject:[self fieldModelWithIdentifier:@"port" text:self.port
		placeholder:TGStr_SocksProxySetup_Port() numeric:YES secure:NO
		focused:[self.focusIdentifier isEqualToString:@"port"]]];
	if ([self isMtproto]) {
		[models addObject:[self fieldModelWithIdentifier:@"secret" text:self.secret
			placeholder:TGStr_SocksProxySetup_Secret() numeric:NO secure:NO
			focused:[self.focusIdentifier isEqualToString:@"secret"]]];
	} else {
		[models addObject:[self fieldModelWithIdentifier:@"username" text:self.username
			placeholder:TGStr_SocksProxySetup_UsernamePlaceholder() numeric:NO secure:NO
			focused:[self.focusIdentifier isEqualToString:@"username"]]];
		[models addObject:[self fieldModelWithIdentifier:@"password" text:self.password
			placeholder:TGStr_SocksProxySetup_PasswordPlaceholder() numeric:NO secure:YES
			focused:[self.focusIdentifier isEqualToString:@"password"]]];
	}
	return models;
}

- (void)reloadModelsAndRefresh {
	self.list.typeModels = [self typeModels];
	self.list.fieldsModels = [self fieldModels];
	[self refreshScreen];
}

- (void)loadModelsWithCompletion:(void (^)(TGProxyEditModels *container, NSError *error))completion {
	TGProxyEditModels *container = [[TGProxyEditModels alloc] init];
	container.type = [self typeModels];
	container.fields = [self fieldModels];
	completion(container, nil);
}

- (void)selectTypeModel:(NSDictionary *)model {
	NSString *identifier = [model objectForKey:@"identifier"];
	if ([identifier isEqualToString:@"type_mtproto"])
		[self chooseType:@"mtproto"];
	else if ([identifier isEqualToString:@"type_socks5"])
		[self chooseType:@"socks5"];
}

- (void)changeFieldsModel:(NSDictionary *)model text:(NSString *)text {
	NSString *identifier = [model objectForKey:@"identifier"];
	if ([identifier isEqualToString:@"server"])
		self.server = text;
	else if ([identifier isEqualToString:@"port"])
		self.port = text;
	else if ([identifier isEqualToString:@"secret"])
		self.secret = text;
	else if ([identifier isEqualToString:@"username"])
		self.username = text;
	else if ([identifier isEqualToString:@"password"])
		self.password = text;
}

#pragma mark - filling and linking

- (void)applyProxyValues:(TDProxy *)proxy {
	if (proxy)
		self.type = TGNetworkProxyKind(proxy.type);

	self.server = proxy.server;

	NSInteger port = proxy.port;
	self.port = port > 0
		? [NSString stringWithFormat:@"%d", (int)port]
		: @"";

	self.secret = TGNetworkProxySecret(proxy.type);
	self.username = TGNetworkProxyUsername(proxy.type);
	self.password = TGNetworkProxyPassword(proxy.type);
}

- (void)applyLink:(NSString *)link announce:(BOOL)announce {
	if (!link.length || self.parsingLink)
		return;
	self.parsingLink = YES;
	__weak typeof(self) weakSelf = self;
	[TGProxyService proxyFromLink:link completion:^(TDProxy *proxy, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.parsingLink = NO;
		if (error) {
			strongSelf.errorText = TGFriendlyErrorText(error.message, TGStr_Login_UnknownError());
			[strongSelf reloadModelsAndRefresh];
			return;
		}
		if (!proxy)
			return;
		[strongSelf fillFromProxy:proxy];
	}];
}

- (void)fillFromProxy:(TDProxy *)proxy {
	[self.view endEditing:YES];
	[self applyProxyValues:proxy];
	self.pasteboardLink = nil;
	[self reloadModelsAndRefresh];
}

- (void)pasteLink {
	NSString *link = self.pasteboardLink ?: TGProxyPasteboardLink();
	if (!link.length)
		return;
	[self applyLink:link announce:YES];
}

- (void)chooseType:(NSString *)picked {
	if ([picked isEqualToString:self.type])
		return;
	[self.view endEditing:YES];
	self.type = picked;
	self.errorText = nil;
	[self reloadModelsAndRefresh];
}

#pragma mark - saving

- (NSString *)trimmed:(NSString *)text {
	return [text stringByTrimmingCharactersInSet:
				   [NSCharacterSet whitespaceAndNewlineCharacterSet]]
		?: @"";
}

- (void)complain:(NSString *)message focusing:(NSString *)identifier {
	TGAlertView *alert = [TGAlertView alloc];
	alert = [alert initWithTitle:TGStr_SocksProxySetup_Title() message:message
						delegate:nil
			   cancelButtonTitle:TGStr_Common_OK()
			   otherButtonTitles:nil];
	[alert show];
	self.focusIdentifier = identifier;
	[self reloadModelsAndRefresh];
	[self focusRequestedField];
	self.focusIdentifier = nil;
	[self reloadModelsAndRefresh];
}

- (TDProxy *)proxyFromForm {
	NSString *server = [self trimmed:self.server];
	if (!server.length) {
		[self complain:TGStr_SocksProxySetup_ErrorNoServer() focusing:@"server"];
		return nil;
	}
	NSInteger port = [[self trimmed:self.port] integerValue];
	if (port <= 0 || port > 65535) {
		[self complain:TGStr_SocksProxySetup_ErrorInvalidPort() focusing:@"port"];
		return nil;
	}

	if ([self isMtproto]) {
		NSString *secret = [self trimmed:self.secret];
		if (!secret.length) {
			[self complain:TGStr_SocksProxySetup_ErrorNoSecret() focusing:@"secret"];
			return nil;
		}
		return TGNetworkProxyForForm(server, port, self.type, secret, nil, nil);
	}
	NSString *username = [self trimmed:self.username];
	NSString *password = self.password;
	return TGNetworkProxyForForm(server, port, self.type, nil, username, password);
}

- (void)save {
	if (self.saving)
		return;
	[self.view endEditing:YES];

	TDProxy *proxy = [self proxyFromForm];
	if (!proxy)
		return;

	self.saving = YES;
	self.errorText = nil;
	[self reloadModelsAndRefresh];
	[self storeProxy:proxy];
}

- (void)storeProxy:(TDProxy *)proxy {
	__weak typeof(self) weakSelf = self;
	void (^done)(TDAddedProxy *, TDError *) = ^(TDAddedProxy *stored, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.saving = NO;
		strongSelf.errorText = error ? TGFriendlyErrorText(error.message, TGStr_Login_UnknownError()) : nil;
		[strongSelf reloadModelsAndRefresh];
		if (error)
			return;
		if (strongSelf.onSaved)
			strongSelf.onSaved();
		[strongSelf.navigationController popViewControllerAnimated:YES];
	};

	NSInteger existingId = self.existing.identifier;
	if (self.existing && existingId > 0) {
		[TGSettingsService activeProxyWithCompletion:^(TDAddedProxy *active, TDError *error) {
			if (error) {
				done(nil, error);
				return;
			}
			[TGProxyService editProxy:existingId to:proxy enable:active.identifier == existingId completion:done];
		}];
	} else {
		[TGProxyService proxiesWithCompletion:^(TDAddedProxies *list, TDError *error) {
			if (error) {
				done(nil, error);
				return;
			}
			[TGProxyService addProxy:proxy enable:list.proxies.count == 0 completion:done];
		}];
	}
}

@end

#pragma mark - the list

@interface TGProxyViewController () <TGProxyListHandler>
@property (nonatomic, strong) TGProxyListBridge *list;
@property (nonatomic, strong) NSArray *proxies;
@property (nonatomic, strong) NSMutableDictionary *pings;
@property (nonatomic, strong) NSMutableDictionary *pingErrors;
@property (nonatomic, strong) TDSeconds *directPing;
@property (nonatomic, strong) TDError *directPingError;
@property (nonatomic, assign) BOOL loaded;
@property (nonatomic, assign) BOOL pinging;
@property (nonatomic, strong) TGActionSheet *currentActionSheet;
@property (nonatomic, assign) NSInteger pendingProxyId;
@property (nonatomic, assign) BOOL broadcasting;
@property (nonatomic, strong) NSString *pasteboardLink;
@property (nonatomic, strong) id connectionStateObserverToken;
@property (nonatomic, strong) id proxyListChangedObserverToken;
@end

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

#pragma mark - data

- (void)loadModelsWithCompletion:(void (^)(TGProxyModels *container, NSError *error))completion {
	__weak typeof(self) weakSelf = self;
	[TGProxyService proxiesWithCompletion:^(TDAddedProxies *list, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		if (error) {
			TGProxyShowError(error);
			TGProxyModels *container = [[TGProxyModels alloc] init];
			container.models = [strongSelf proxyModels];
			completion(container, nil);
			return;
		}
		strongSelf.proxies = list.proxies;
		TGProxyModels *container = [[TGProxyModels alloc] init];
		container.models = [strongSelf proxyModels];
		completion(container, nil);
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

- (TDAddedProxy *)enabledProxy {
	for (TDAddedProxy *proxy in self.proxies)
		if (proxy.isEnabled)
			return proxy;
	return nil;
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

#pragma mark - the screen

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

- (void)selectModel:(NSDictionary *)model {
	if (TGProxyIsDirect(model[@"isDirect"]))
		[self disable];
	else
		[self enableProxy:model[@"proxy"]];
}

- (void)longPressModel:(NSDictionary *)model {
	[self showSheetForProxy:model[@"proxy"] atRowWithIdentifier:TGProxyIdentifier(model[@"identifier"])];
}

- (void)removeModel:(NSDictionary *)model {
	[self deleteProxy:model[@"proxy"]];
}

- (void)addTapped {
	[self presentFormForProxy:nil];
}

- (void)scanTapped {
	[self scanProxyCode];
}

- (void)pasteTapped {
	[self addFromPasteboardLink];
}

#pragma mark - actions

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

- (BOOL)looksLikeProxyLink:(NSString *)payload {
	NSString *text = [payload stringByTrimmingCharactersInSet:
			[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (!text.length)
		return NO;
	if ([text rangeOfString:@"tg://proxy"].location == 0)
		return YES;
	if ([text rangeOfString:@"tg://socks"].location == 0)
		return YES;
	if ([text rangeOfString:@"t.me/proxy"].location != NSNotFound)
		return YES;
	return [text rangeOfString:@"t.me/socks"].location != NSNotFound;
}

- (void)openProxyFormForScannedLink:(NSString *)link scanner:(TGQRViewController *)scanner {
	__weak typeof(self) weakSelf = self;
	__weak TGQRViewController *weakScanner = scanner;
	[TGProxyService proxyFromLink:link completion:^(TDProxy *proxy, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error || !proxy) {
			[weakScanner resumeScanning];
			return;
		}
		[strongSelf.navigationController popToViewController:strongSelf animated:NO];
		[strongSelf presentFormForProxy:nil withLink:link];
	}];
}

- (void)scanProxyCode {
	TGQRViewController *scanner = [[TGQRViewController alloc] init];
	__weak typeof(self) weakSelf = self;
	__weak TGQRViewController *weakScanner = scanner;
	scanner.onCode = ^BOOL(NSString *payload) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || ![strongSelf looksLikeProxyLink:payload])
			return NO;
		[strongSelf openProxyFormForScannedLink:payload scanner:weakScanner];
		return YES;
	};
	[self.navigationController pushViewController:scanner animated:YES];
}

- (void)addFromPasteboardLink {
	NSString *link = TGProxyPasteboardLink();
	if (!link.length) {
		self.pasteboardLink = nil;
		[self refreshScreen];
		return;
	}

	__weak typeof(self) weakSelf = self;
	[TGProxyService proxyFromLink:link completion:^(TDProxy *proxy, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (error || !proxy) {
			strongSelf.pasteboardLink = nil;
			[strongSelf refreshScreen];
			return;
		}
		[strongSelf presentFormForProxy:nil withLink:link];
	}];
}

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

#pragma mark - the per-proxy sheet

- (void)showSheetForProxy:(TDAddedProxy *)proxy atRowWithIdentifier:(NSString *)identifier {
	self.pendingProxyId = proxy.identifier;

	NSMutableArray *actions = [NSMutableArray array];
	BOOL supported = TGProxyIsSupported(proxy);
	if (!proxy.isEnabled && supported) {
		TGActionSheetAction *useAction = [TGActionSheetAction alloc];
		[actions addObject:[useAction initWithTitle:TGStr_SocksProxySetup_UseProxy()
											 action:@"use"]];
	}
	if (supported)
		[actions addObject:[[TGActionSheetAction alloc] initWithTitle:TGStr_Common_Edit() action:@"edit"]];
	TGActionSheetAction *linkAction = [TGActionSheetAction alloc];
	[actions addObject:[linkAction initWithTitle:TGStr_GroupInfo_InviteLink_CopyLink()
										  action:@"link"]];
	TGActionSheetAction *delAction = [TGActionSheetAction alloc];
	[actions addObject:[delAction initWithTitle:TGStr_Common_Delete()
										 action:@"delete"
										   type:TGActionSheetActionTypeDestructive]];
	TGActionSheetAction *cancelAction = [TGActionSheetAction alloc];
	[actions addObject:[cancelAction initWithTitle:TGStr_Common_Cancel()
											action:@"cancel"
											  type:TGActionSheetActionTypeCancel]];

	__weak typeof(self) weakSelf = self;
	TGActionSheet *sheet = [TGActionSheet alloc];
	self.currentActionSheet = [sheet initWithTitle:TGProxyServerLine(proxy)
										   actions:actions
									   actionBlock:^(__unused id target, NSString *action) {
										   __strong typeof(weakSelf) strongSelf = weakSelf;
										   if (!strongSelf)
											   return;
										   strongSelf.currentActionSheet = nil;
										   TDAddedProxy *current = [strongSelf proxyWithId:strongSelf.pendingProxyId];
										   strongSelf.pendingProxyId = 0;
										   if (!current)
											   return;
										   if ([action isEqualToString:@"use"])
											   [strongSelf enableProxy:current];
										   else if ([action isEqualToString:@"edit"])
											   [strongSelf presentFormForProxy:current];
										   else if ([action isEqualToString:@"link"])
											   [strongSelf shareLinkForProxy:current];
										   else if ([action isEqualToString:@"delete"])
											   [strongSelf deleteProxy:current];
									   }
											target:self];
	[self.currentActionSheet tg_showFromRect:[self anchorRectForRowWithIdentifier:identifier]
									  inView:self.tableView];
}

- (CGRect)anchorRectForRowWithIdentifier:(NSString *)identifier {
	CGRect rect = [self rectForRowWithIdentifier:identifier];
	if (CGRectIsNull(rect) || CGRectIsEmpty(rect))
		return CGRectMake(CGRectGetMidX(self.tableView.bounds), CGRectGetMidY(self.tableView.bounds), 1, 1);
	return rect;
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
