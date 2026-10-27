#import "TGProxyViewController.h"
#import "TGProxyScreen.h"
#import "TGProxyEditScreen.h"
#import "TGTableRow.h"
#import "TGFriendlyError.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Network.h"
#import "TGTheme.h"
#import "TGActionSheet.h"
#import "TGAlertView.h"
#import "TGQRViewController.h"
#import "TGProxyLinkInText.h"

static NSString *TGProxyTypeTitle(NSString *type) {
	if ([type isEqualToString:@"mtproto"])
		return TGStr_SocksProxySetup_ProxyTelegram();
	if ([type isEqualToString:@"http"])
		return TGStr_SocksProxySetup_ProxyHTTP();
	return TGStr_ChatSettings_ConnectionType_UseSocks5();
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

static NSString *TGProxyServerLine(NSDictionary *proxy) {
	NSString *server = [proxy[@"server"] isKindOfClass:[NSString class]]
		? proxy[@"server"]
		: @"";
	NSInteger port = [proxy[@"port"] integerValue];
	if (!server.length)
		return TGStr_SocksProxySetup_UnnamedProxy();
	if (port <= 0)
		return server;
	return [NSString stringWithFormat:@"%@:%d", server, (int)port];
}

#pragma mark - the add / edit form

@interface TGProxyEditViewController : TGTableScreenController
@property (nonatomic, strong) NSDictionary *existing;
@property (nonatomic, copy) void (^onSaved)(void);
@property (nonatomic, strong) NSString *initialLink;
@end

@interface TGProxyEditViewController () <TGProxyEditScreenSource>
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
@end

@implementation TGProxyEditViewController

- (instancetype)init {
	__block __weak TGProxyEditViewController *source = nil;
	self = [super initWithBuilder:^{ return TGProxyEditScreenBuild(source); } style:TGProxyEditScreenStyle()];
	if (!self)
		return nil;
	source = self;
	self.type = @"mtproto";
	return self;
}

- (void)viewDidLoad {
	[self applyProxyValues:self.existing];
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
		[self refreshScreen];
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

- (NSString *)fieldsFooter {
	if ([self isMtproto])
		return TGStr_SocksProxySetup_MTProtoFormFooter();
	return TGStr_SocksProxySetup_Socks5FormFooter();
}

- (BOOL)isMtproto {
	return [self.type isEqualToString:@"mtproto"];
}

- (NSArray *)typeRows {
	__weak typeof(self) weakSelf = self;

	TGTableRow *mtproto = [TGTableRow valueRowWithIdentifier:@"type_mtproto"
													   title:TGStr_SocksProxySetup_ProxyTelegram()
													  detail:@""
													copyable:NO];
	mtproto.checked = [self isMtproto];
	mtproto.action = ^{
		[weakSelf chooseType:@"mtproto"];
	};

	TGTableRow *socks = [TGTableRow valueRowWithIdentifier:@"type_socks5"
													 title:TGStr_ChatSettings_ConnectionType_UseSocks5()
													detail:@""
												  copyable:NO];
	socks.checked = ![self isMtproto];
	socks.action = ^{
		[weakSelf chooseType:@"socks5"];
	};

	return @[mtproto, socks];
}

- (TGTableRow *)fieldRowWithIdentifier:(NSString *)identifier
						   placeholder:(NSString *)placeholder
								  text:(NSString *)text
							   numeric:(BOOL)numeric
								secure:(BOOL)secure
							   changed:(void (^)(NSString *text))changed {
	TGTableRow *row = [TGTableRow textRowWithIdentifier:identifier
												  title:@""
												   text:text
											placeholder:placeholder
												numeric:numeric
												 secure:secure
												changed:changed];
	row.exactText = YES;
	row.focusesOnShow = [self.focusIdentifier isEqualToString:identifier];
	return row;
}

- (NSArray *)fieldRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];

	TGTableRow *server = [self fieldRowWithIdentifier:@"server"
										  placeholder:TGStr_SocksProxySetup_Hostname()
												 text:self.server
											  numeric:NO
											   secure:NO
											  changed:^(NSString *text) {
												  weakSelf.server = text;
											  }];
	if (!self.existing && !self.server.length)
		server.focusesOnShow = YES;
	[rows addObject:server];

	[rows addObject:[self fieldRowWithIdentifier:@"port"
									 placeholder:TGStr_SocksProxySetup_Port()
											text:self.port
										 numeric:YES
										  secure:NO
										 changed:^(NSString *text) {
											 weakSelf.port = text;
										 }]];

	if ([self isMtproto]) {
		[rows addObject:[self fieldRowWithIdentifier:@"secret"
										 placeholder:TGStr_SocksProxySetup_Secret()
												text:self.secret
											 numeric:NO
											  secure:NO
											 changed:^(NSString *text) {
												 weakSelf.secret = text;
											 }]];
	} else {
		[rows addObject:[self fieldRowWithIdentifier:@"username"
										 placeholder:TGStr_SocksProxySetup_UsernamePlaceholder()
												text:self.username
											 numeric:NO
											  secure:NO
											 changed:^(NSString *text) {
												 weakSelf.username = text;
											 }]];
		[rows addObject:[self fieldRowWithIdentifier:@"password"
										 placeholder:TGStr_SocksProxySetup_PasswordPlaceholder()
												text:self.password
											 numeric:NO
											  secure:YES
											 changed:^(NSString *text) {
												 weakSelf.password = text;
											 }]];
	}
	return rows;
}

#pragma mark - filling and linking

- (void)applyProxyValues:(NSDictionary *)proxy {
	NSString *type = proxy[@"type"];
	if ([type isKindOfClass:[NSString class]] && type.length)
		self.type = type;

	self.server = [proxy[@"server"] isKindOfClass:[NSString class]]
		? proxy[@"server"]
		: @"";

	NSInteger port = [proxy[@"port"] respondsToSelector:@selector(integerValue)]
		? [proxy[@"port"] integerValue]
		: 0;
	self.port = port > 0
		? [NSString stringWithFormat:@"%d", (int)port]
		: @"";

	self.secret = [proxy[@"secret"] isKindOfClass:[NSString class]]
		? proxy[@"secret"]
		: @"";
	self.username = [proxy[@"username"] isKindOfClass:[NSString class]]
		? proxy[@"username"]
		: @"";
	self.password = [proxy[@"password"] isKindOfClass:[NSString class]]
		? proxy[@"password"]
		: @"";
}

- (void)applyLink:(NSString *)link announce:(BOOL)announce {
	if (!link.length || self.parsingLink)
		return;
	self.parsingLink = YES;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] proxyFromLink:link completion:^(NSDictionary *proxy) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.parsingLink = NO;
		if (![proxy isKindOfClass:[NSDictionary class]] || !proxy.count)
			return;
		[strongSelf fillFromProxy:proxy];
	}];
}

- (void)fillFromProxy:(NSDictionary *)proxy {
	[self.view endEditing:YES];
	[self applyProxyValues:proxy];
	self.pasteboardLink = nil;
	[self refreshScreen];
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
	[self refreshScreen];
}

#pragma mark - saving

- (NSString *)trimmed:(NSString *)text {
	return [text stringByTrimmingCharactersInSet:
				   [NSCharacterSet whitespaceAndNewlineCharacterSet]]
		?: @"";
}

- (void)complain:(NSString *)message focusing:(NSString *)identifier {
	UIAlertView *alert = [UIAlertView alloc];
	alert = [alert initWithTitle:TGStr_SocksProxySetup_Title() message:message
						delegate:nil
			   cancelButtonTitle:TGStr_Common_OK()
			   otherButtonTitles:nil];
	[alert show];
	self.focusIdentifier = identifier;
	[self refreshScreen];
	[self focusRequestedField];
	self.focusIdentifier = nil;
	[self refreshScreen];
}

- (NSDictionary *)proxyFromForm {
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

	NSMutableDictionary *proxy = [NSMutableDictionary dictionary];
	proxy[@"server"] = server;
	proxy[@"port"] = [NSNumber numberWithInteger:port];
	proxy[@"type"] = self.type;

	if ([self isMtproto]) {
		NSString *secret = [self trimmed:self.secret];
		if (!secret.length) {
			[self complain:TGStr_SocksProxySetup_ErrorNoSecret() focusing:@"secret"];
			return nil;
		}
		proxy[@"secret"] = secret;
	} else {
		NSString *username = [self trimmed:self.username];
		NSString *password = self.password ?: @"";
		if (username.length)
			proxy[@"username"] = username;
		if (password.length)
			proxy[@"password"] = password;
	}
	return proxy;
}

- (void)save {
	if (self.saving)
		return;
	[self.view endEditing:YES];

	NSDictionary *proxy = [self proxyFromForm];
	if (!proxy)
		return;

	self.saving = YES;
	[self refreshScreen];
	[self storeProxy:proxy];
}

- (void)storeProxy:(NSDictionary *)proxy {
	__weak typeof(self) weakSelf = self;
	void (^done)(NSDictionary *, NSString *) = ^(NSDictionary *stored, NSString *errorMessage) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.saving = NO;
		[strongSelf refreshScreen];
		if (!stored) {
			UIAlertView *alert = [UIAlertView alloc];
			alert = [alert initWithTitle:TGStr_SocksProxySetup_Title()
								  message:TGFriendlyErrorText(errorMessage,
											  TGStr_Login_UnknownError())
								 delegate:nil
						cancelButtonTitle:TGStr_Common_OK()
						otherButtonTitles:nil];
			[alert show];
			return;
		}
		if (strongSelf.onSaved)
			strongSelf.onSaved();
		[strongSelf.navigationController popViewControllerAnimated:YES];
	};

	NSInteger existingId = [self.existing[@"id"] integerValue];
	if (self.existing && existingId > 0) {
		[[TGClient shared] activeProxyIdWithCompletion:^(NSInteger activeId) {
			[[TGClient shared] editProxy:existingId to:proxy enable:activeId == existingId completion:done];
		}];
	} else {
		[[TGClient shared] proxiesWithCompletion:^(NSArray *proxies) {
			[[TGClient shared] addProxy:proxy enable:proxies.count == 0 completion:done];
		}];
	}
}

@end

#pragma mark - the list

@interface TGProxyViewController () <TGProxyScreenSource>
@property (nonatomic, strong) NSArray *proxies;
@property (nonatomic, strong) NSMutableDictionary *pings;
@property (nonatomic, strong) NSNumber *directPing;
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
	__block __weak TGProxyViewController *source = nil;
	self = [super initWithBuilder:^{ return TGProxyScreenBuild(source); } style:TGProxyScreenStyle()];
	if (!self)
		return nil;
	source = self;
	self.proxies = [NSArray array];
	self.pings = [NSMutableDictionary dictionary];
	self.pendingProxyId = 0;
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self reload];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
	self.pasteboardLink = TGProxyPasteboardLink();

	if (!self.broadcasting) {
		self.broadcasting = YES;
		NSNotificationCenter *centre = [NSNotificationCenter defaultCenter];
		__weak typeof(self) weakSelf = self;
		self.connectionStateObserverToken = [centre
			addObserverForName:TGConnectionStateDidChangeNotification
						object:nil
						 queue:[NSOperationQueue mainQueue]
					usingBlock:^(NSNotification *note) {
						__strong typeof(weakSelf) strongSelf = weakSelf;
						if (!strongSelf)
							return;
						[strongSelf refreshScreen];
					}];
		self.proxyListChangedObserverToken = [centre
			addObserverForName:TGProxyListDidChangeNotification
						object:nil
						 queue:[NSOperationQueue mainQueue]
					usingBlock:^(NSNotification *note) {
						__strong typeof(weakSelf) strongSelf = weakSelf;
						if (!strongSelf)
							return;
						[strongSelf proxyListChanged];
					}];
		[[TGClient shared] beginBroadcastingConnectionState];
	}
	[self refreshScreen];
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
		[[TGClient shared] endBroadcastingConnectionState];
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
		[[TGClient shared] endBroadcastingConnectionState];
	}
}

- (void)proxyListChanged {
	if (self.isViewLoaded && self.view.window)
		[self reload];
}

#pragma mark - data

- (void)reload {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] proxiesWithCompletion:^(NSArray *proxies) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loaded = YES;
		strongSelf.proxies = proxies ?: [NSArray array];
		[strongSelf refreshScreen];
		[strongSelf measurePings];
	}];
}

- (void)measurePings {
	if (self.pinging)
		return;
	self.pinging = YES;

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] pingProxy:nil completion:^(double seconds) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.directPing = [NSNumber numberWithDouble:seconds];
		[strongSelf refreshScreen];
	}];

	if (!self.proxies.count) {
		self.pinging = NO;
		return;
	}

	[[TGClient shared] pingAllProxiesWithCompletion:^(NSDictionary *secondsByProxyId) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.pinging = NO;
		if ([secondsByProxyId isKindOfClass:[NSDictionary class]])
			[strongSelf.pings addEntriesFromDictionary:secondsByProxyId];
		[strongSelf refreshScreen];
	}];
}

- (NSDictionary *)enabledProxy {
	for (NSDictionary *proxy in self.proxies)
		if ([proxy[@"isEnabled"] boolValue])
			return proxy;
	return nil;
}

- (NSString *)pingTextForProxy:(NSDictionary *)proxy {
	id key = proxy[@"id"];
	NSNumber *seconds = proxy ? (key ? self.pings[key] : nil) : self.directPing;
	if (![seconds isKindOfClass:[NSNumber class]])
		seconds = nil;
	if (!seconds)
		return self.pinging ? TGStr_SocksProxySetup_ProxyStatusChecking() : nil;
	double value = [seconds doubleValue];
	if (value < 0)
		return TGStr_SocksProxySetup_ProxyStatusUnavailable();
	return TGStr_SocksProxySetup_ProxyStatusPing([@((int)(value * 1000.0 + 0.5)) stringValue]);
}

#pragma mark - the screen

- (NSString *)statusText {
	NSString *title = [[TGClient shared] connectionStateTitle];
	if (title.length)
		return title;
	return TGStr_SocksProxySetup_ProxyStatusConnected();
}

- (NSString *)statusDetail {
	NSDictionary *enabled = [self enabledProxy];
	if (!enabled)
		return TGStr_SocksProxySetup_DirectConnection();
	return [NSString stringWithFormat:@"%@ - %@",
		TGProxyTypeTitle(enabled[@"type"]), TGProxyServerLine(enabled)];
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

- (NSArray *)proxyRows {
	__weak typeof(self) weakSelf = self;
	NSMutableArray *rows = [NSMutableArray array];

	TGTableRow *direct = [TGTableRow subtitleRowWithIdentifier:@"proxy_none"
														 title:TGStr_SocksProxySetup_TypeNone()
													  subtitle:[self pingTextForProxy:nil] ?: @""
														action:^{
															[weakSelf disable];
														}];
	direct.checked = [self enabledProxy] == nil;
	[rows addObject:direct];

	NSInteger index = 0;
	for (NSDictionary *candidate in self.proxies) {
		NSDictionary *proxy = candidate;
		NSString *identifier = [NSString stringWithFormat:@"proxy_%ld", (long)index];
		NSString *ping = [self pingTextForProxy:proxy];
		NSString *detail = ping.length
			? [NSString stringWithFormat:@"%@ - %@", TGProxyTypeTitle(proxy[@"type"]), ping]
			: TGProxyTypeTitle(proxy[@"type"]);
		TGTableRow *row = [TGTableRow subtitleRowWithIdentifier:identifier
														  title:TGProxyServerLine(proxy)
													   subtitle:detail
														 action:^{
															 [weakSelf enableProxy:proxy];
														 }];
		row.checked = [proxy[@"isEnabled"] boolValue];
		row.removeTitle = TGStr_Common_Delete();
		row.removeAction = ^{
			[weakSelf deleteProxy:proxy];
		};
		row.longPressAction = ^{
			[weakSelf showSheetForProxy:proxy atRowWithIdentifier:identifier];
		};
		[rows addObject:row];
		index++;
	}
	return rows;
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

- (void)enableProxy:(NSDictionary *)proxy {
	NSInteger proxyId = [proxy[@"id"] integerValue];
	if (proxyId <= 0)
		return;

	NSMutableArray *updated = [NSMutableArray array];
	for (NSDictionary *candidate in self.proxies) {
		NSMutableDictionary *copy = [NSMutableDictionary dictionaryWithDictionary:candidate];
		copy[@"isEnabled"] = [NSNumber numberWithBool:
				[candidate[@"id"] integerValue] == proxyId];
		[updated addObject:copy];
	}
	self.proxies = updated;
	[self refreshScreen];

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] enableProxy:proxyId completion:^(BOOL ok) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf reload];
	}];
}

- (void)disable {
	NSMutableArray *updated = [NSMutableArray array];
	for (NSDictionary *candidate in self.proxies) {
		NSMutableDictionary *copy = [NSMutableDictionary dictionaryWithDictionary:candidate];
		copy[@"isEnabled"] = [NSNumber numberWithBool:NO];
		[updated addObject:copy];
	}
	self.proxies = updated;
	[self refreshScreen];

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] disableProxyWithCompletion:^(BOOL ok) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		[strongSelf reload];
	}];
}

- (void)deleteProxy:(NSDictionary *)proxy {
	NSInteger proxyId = [proxy[@"id"] integerValue];
	if (proxyId <= 0)
		return;

	NSMutableArray *remaining = [NSMutableArray arrayWithArray:self.proxies];
	[remaining removeObject:proxy];
	self.proxies = remaining;
	if (proxy[@"id"])
		[self.pings removeObjectForKey:proxy[@"id"]];
	[self refreshScreen];

	__weak typeof(self) weakSelf = self;
	[[TGClient shared] removeProxy:proxyId completion:^(BOOL ok) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		[strongSelf reload];
	}];
}

- (void)shareLinkForProxy:(NSDictionary *)proxy {
	[[TGClient shared] proxyLinkFor:proxy completion:^(NSString *link) {
		if (!link.length)
			return;
		[UIPasteboard generalPasteboard].string = link;
		UIAlertView *alert = [UIAlertView alloc];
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
	[[TGClient shared] proxyFromLink:link completion:^(NSDictionary *proxy) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (![proxy isKindOfClass:[NSDictionary class]] || !proxy.count) {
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
	[[TGClient shared] proxyFromLink:link completion:^(NSDictionary *proxy) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		if (![proxy isKindOfClass:[NSDictionary class]] || !proxy.count) {
			strongSelf.pasteboardLink = nil;
			[strongSelf refreshScreen];
			return;
		}
		[strongSelf presentFormForProxy:nil withLink:link];
	}];
}

- (void)presentFormForProxy:(NSDictionary *)proxy {
	[self presentFormForProxy:proxy withLink:nil];
}

- (void)presentFormForProxy:(NSDictionary *)proxy withLink:(NSString *)link {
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

- (void)showSheetForProxy:(NSDictionary *)proxy atRowWithIdentifier:(NSString *)identifier {
	self.pendingProxyId = [proxy[@"id"] integerValue];

	NSMutableArray *actions = [NSMutableArray array];
	if (![proxy[@"isEnabled"] boolValue]) {
		TGActionSheetAction *useAction = [TGActionSheetAction alloc];
		[actions addObject:[useAction initWithTitle:TGStr_SocksProxySetup_UseProxy()
											 action:@"use"]];
	}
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
										   NSDictionary *current = [strongSelf proxyWithId:strongSelf.pendingProxyId];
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

- (NSDictionary *)proxyWithId:(NSInteger)proxyId {
	if (proxyId <= 0)
		return nil;
	for (NSDictionary *proxy in self.proxies)
		if ([proxy[@"id"] integerValue] == proxyId)
			return proxy;
	return nil;
}

@end
