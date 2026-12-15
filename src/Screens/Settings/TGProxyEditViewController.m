#import "TGProxyViewController.h"
#import "TGNotificationCatalog.h"
#import "TGProxyListBridge.h"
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
#import "TGProxyEditViewController.h"
#import "TGProxyHelpers.h"

@interface TGProxyEditViewController () <TGProxyEditListHandler>
@property (nonatomic, strong) TGProxyEditListBridge *list;
@property (nonatomic, assign) TDProxyTypeKind type;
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
	self.type = TDProxyTypeKindProxyTypeMtproto;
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
	return self.type == TDProxyTypeKindProxyTypeMtproto;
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
		[self chooseType:TDProxyTypeKindProxyTypeMtproto];
	else if ([identifier isEqualToString:@"type_socks5"])
		[self chooseType:TDProxyTypeKindProxyTypeSocks5];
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

- (void)chooseType:(TDProxyTypeKind)picked {
	if (picked == self.type)
		return;
	[self.view endEditing:YES];
	self.type = picked;
	self.errorText = nil;
	[self reloadModelsAndRefresh];
}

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
	[TGProxyService storeProxy:proxy existingId:existingId completion:done];
}

@end
