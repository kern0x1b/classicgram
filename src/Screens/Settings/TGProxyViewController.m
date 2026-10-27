#import "TGTextFieldStyle.h"
#import "TGListBackground.h"
#import "TGProxyViewController.h"
#import "TGProxyScreen.h"
#import "TGTableRow.h"
#import "TGFriendlyError.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGClient+Network.h"
#import "TGTheme.h"
#import "TGIcons.h"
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

@interface TGProxyEditViewController : UITableViewController <UITextFieldDelegate>
@property (nonatomic, strong) NSDictionary *existing;
@property (nonatomic, copy) void (^onSaved)(void);
@property (nonatomic, strong) NSString *type;
@property (nonatomic, strong) UITextField *serverField;
@property (nonatomic, strong) UITextField *portField;
@property (nonatomic, strong) UITextField *secretField;
@property (nonatomic, strong) UITextField *usernameField;
@property (nonatomic, strong) UITextField *passwordField;
@property (nonatomic, assign) BOOL saving;
@property (nonatomic, strong) NSString *pasteboardLink;
@property (nonatomic, strong) NSString *initialLink;
@property (nonatomic, assign) BOOL parsingLink;
@end

static UIView *TGProxyCheckAccessory(void) {
	UIImage *art = [UIImage imageNamed:@"ListCheck.png"];
	if (!art)
		return nil;
	UIImageView *view = [[UIImageView alloc] initWithImage:art
										  highlightedImage:
											  [UIImage imageNamed:@"ListCheck_Highlighted.png"]];
	view.frame = CGRectMake(0, 0, art.size.width, art.size.height);
	return view;
}

@implementation TGProxyEditViewController

- (instancetype)init {
	self = [super initWithStyle:UITableViewStyleGrouped];
	if (self)
		self.type = @"mtproto";
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	self.title = self.existing ? TGStr_SocksProxySetup_AddProxyTitle() : TGStr_SocksProxySetup_AddProxy();
	if ([self respondsToSelector:@selector(setEdgesForExtendedLayout:)])
		self.edgesForExtendedLayout = UIRectEdgeNone;
	self.tableView.backgroundColor = TGGroupedListBackground();
	self.tableView.separatorColor = [[TGTheme shared] groupedSeparatorColour];

	UIButton *done = [TGIcons headerButtonWithTitle:TGStr_Common_Done() bold:YES
											 target:self
											 action:@selector(save)];
	self.navigationItem.rightBarButtonItem =
		[[UIBarButtonItem alloc] initWithCustomView:done];

	self.serverField = [self fieldWithPlaceholder:TGStr_SocksProxySetup_Hostname() text:self.existing[@"server"]];
	self.serverField.keyboardType = UIKeyboardTypeURL;
	self.serverField.autocapitalizationType = UITextAutocapitalizationTypeNone;
	self.serverField.autocorrectionType = UITextAutocorrectionTypeNo;

	NSString *port = nil;
	if ([self.existing[@"port"] respondsToSelector:@selector(integerValue)] && [self.existing[@"port"] integerValue] > 0)
		port = [NSString stringWithFormat:@"%d", (int)[self.existing[@"port"] integerValue]];
	self.portField = [self fieldWithPlaceholder:TGStr_SocksProxySetup_Port() text:port];
	self.portField.keyboardType = UIKeyboardTypeNumberPad;

	self.secretField = [self fieldWithPlaceholder:TGStr_SocksProxySetup_Secret() text:self.existing[@"secret"]];
	self.secretField.autocapitalizationType = UITextAutocapitalizationTypeNone;
	self.secretField.autocorrectionType = UITextAutocorrectionTypeNo;

	self.usernameField = [self fieldWithPlaceholder:TGStr_SocksProxySetup_UsernamePlaceholder()
											   text:self.existing[@"username"]];
	self.usernameField.autocapitalizationType = UITextAutocapitalizationTypeNone;
	self.usernameField.autocorrectionType = UITextAutocorrectionTypeNo;

	self.passwordField = [self fieldWithPlaceholder:TGStr_SocksProxySetup_PasswordPlaceholder()
											   text:self.existing[@"password"]];
	self.passwordField.secureTextEntry = YES;

	NSString *existingType = self.existing[@"type"];
	if ([existingType isKindOfClass:[NSString class]] && existingType.length)
		self.type = existingType;

	if (self.initialLink.length)
		[self applyLink:self.initialLink announce:NO];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
	if (!self.existing) {
		NSString *link = TGProxyPasteboardLink();
		if (![link isEqualToString:self.pasteboardLink]) {
			self.pasteboardLink = link;
			[self.tableView reloadData];
		}
	}
}

- (void)viewDidAppear:(BOOL)animated {
	[super viewDidAppear:animated];
	if (!self.existing && !self.serverField.text.length)
		[self.serverField becomeFirstResponder];
}

- (BOOL)showsPasteRow {
	return !self.existing && self.pasteboardLink.length > 0;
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

	NSString *type = proxy[@"type"];
	if ([type isKindOfClass:[NSString class]] && type.length)
		self.type = type;

	NSString *server = [proxy[@"server"] isKindOfClass:[NSString class]]
		? proxy[@"server"]
		: @"";
	self.serverField.text = server;

	NSInteger port = [proxy[@"port"] respondsToSelector:@selector(integerValue)]
		? [proxy[@"port"] integerValue]
		: 0;
	self.portField.text = port > 0
		? [NSString stringWithFormat:@"%d", (int)port]
		: @"";

	self.secretField.text = [proxy[@"secret"] isKindOfClass:[NSString class]]
		? proxy[@"secret"]
		: @"";
	self.usernameField.text = [proxy[@"username"] isKindOfClass:[NSString class]]
		? proxy[@"username"]
		: @"";
	self.passwordField.text = [proxy[@"password"] isKindOfClass:[NSString class]]
		? proxy[@"password"]
		: @"";

	self.pasteboardLink = nil;
	[self.tableView reloadData];
}

- (void)pasteLink {
	NSString *link = self.pasteboardLink ?: TGProxyPasteboardLink();
	if (!link.length)
		return;
	[self applyLink:link announce:YES];
}

- (UITextField *)fieldWithPlaceholder:(NSString *)placeholder text:(id)text {
	UITextField *field = [[UITextField alloc] initWithFrame:CGRectMake(15, 12, 290, 22)];
	field.placeholder = placeholder;
	field.text = [text isKindOfClass:[NSString class]] ? text : @"";
	field.font = TGTextFieldFont();
	field.backgroundColor = [UIColor clearColor];
	field.clearButtonMode = UITextFieldViewModeWhileEditing;
	field.autoresizingMask = UIViewAutoresizingFlexibleWidth;
	field.textColor = [[TGTheme shared] primaryTextColour];
	field.returnKeyType = UIReturnKeyDone;
	field.delegate = self;
	TGStyleTextField(field);
	return field;
}

- (BOOL)textFieldShouldReturn:(UITextField *)field {
	[field resignFirstResponder];
	return NO;
}

- (BOOL)isMtproto {
	return [self.type isEqualToString:@"mtproto"];
}

- (NSArray *)fields {
	NSMutableArray *fields = [NSMutableArray array];
	[fields addObject:self.serverField];
	[fields addObject:self.portField];
	if ([self isMtproto]) {
		[fields addObject:self.secretField];
	} else {
		[fields addObject:self.usernameField];
		[fields addObject:self.passwordField];
	}
	return fields;
}

- (NSString *)headerTitleForSection:(NSInteger)section {
	if (section == 0)
		return TGStr_SocksProxySetup_ProxyType();
	if (section == 1)
		return TGStr_SocksProxySetup_Connection();
	return nil;
}

- (NSString *)footerTitleForSection:(NSInteger)section {
	if (section == 2)
		return TGStr_SocksProxySetup_PasteLinkFooter();
	if (section != 1)
		return nil;
	if ([self isMtproto])
		return TGStr_SocksProxySetup_MTProtoFormFooter();
	return TGStr_SocksProxySetup_Socks5FormFooter();
}

- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
	NSString *title = [self headerTitleForSection:section];
	if (!title)
		return 12;
	return [[TGTheme shared] groupedHeaderHeightForTitle:title];
}

- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
	TGTheme *theme = [TGTheme shared];
	return [theme groupedHeaderViewWithTitle:[self headerTitleForSection:section]
									   width:tableView.bounds.size.width];
}

- (CGFloat)tableView:(UITableView *)tableView heightForFooterInSection:(NSInteger)section {
	NSString *title = [self footerTitleForSection:section];
	if (!title)
		return 1;
	TGTheme *theme = [TGTheme shared];
	return [theme groupedCommentHeightForText:title
										width:tableView.bounds.size.width];
}

- (UIView *)tableView:(UITableView *)tableView viewForFooterInSection:(NSInteger)section {
	TGTheme *theme = [TGTheme shared];
	return [theme groupedCommentViewWithText:[self footerTitleForSection:section]
									   width:tableView.bounds.size.width];
}

#pragma mark - table

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
	return [self showsPasteRow] ? 3 : 2;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
	if (section == 0)
		return 2;
	if (section == 2)
		return 1;
	return (NSInteger)[self fields].count;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
	return 44;
}

- (UITableViewCell *)tableView:(UITableView *)tableView
		 cellForRowAtIndexPath:(NSIndexPath *)indexPath {
	if (indexPath.section == 0) {
		UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"type"];
		if (!cell)
			cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault
										  reuseIdentifier:@"type"];
		[[TGTheme shared] styleCell:cell];
		cell.textLabel.font = [UIFont boldSystemFontOfSize:17];
		cell.textLabel.text = indexPath.row == 0 ? TGStr_SocksProxySetup_ProxyTelegram() : TGStr_ChatSettings_ConnectionType_UseSocks5();
		BOOL chosen = (indexPath.row == 0) == [self isMtproto];
		cell.textLabel.textColor = chosen ? [[TGTheme shared] groupedInfoColour]
										  : [[TGTheme shared] groupedTitleColour];
		UIView *check = chosen ? TGProxyCheckAccessory() : nil;
		if (chosen && !check)
			cell.accessoryType = UITableViewCellAccessoryCheckmark;
		else
			cell.accessoryType = UITableViewCellAccessoryNone;
		cell.accessoryView = check;
		return cell;
	}

	if (indexPath.section == 2) {
		UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"paste"];
		if (!cell)
			cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault
										  reuseIdentifier:@"paste"];
		[[TGTheme shared] styleCell:cell];
		cell.accessoryType = UITableViewCellAccessoryNone;
		cell.accessoryView = nil;
		cell.selectionStyle = UITableViewCellSelectionStyleBlue;
		cell.textLabel.font = [UIFont boldSystemFontOfSize:17];
		cell.textLabel.textColor = [[TGTheme shared] groupedActionColour];
		cell.textLabel.text = TGStr_SocksProxySetup_PasteFromClipboard();
		return cell;
	}

	UITableViewCell *bareCell = [UITableViewCell alloc];
	UITableViewCell *cell = [bareCell initWithStyle:UITableViewCellStyleDefault
									reuseIdentifier:nil];
	[[TGTheme shared] styleCell:cell];
	cell.selectionStyle = UITableViewCellSelectionStyleNone;
	UITextField *field = [self fields][indexPath.row];
	field.frame = CGRectMake(15, 11, tableView.bounds.size.width - 50, 22);
	[cell.contentView addSubview:field];
	return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
	[tableView deselectRowAtIndexPath:indexPath animated:YES];
	if (indexPath.section == 2) {
		[self pasteLink];
		return;
	}
	if (indexPath.section != 0)
		return;
	NSString *picked = indexPath.row == 0 ? @"mtproto" : @"socks5";
	if ([picked isEqualToString:self.type])
		return;
	[self.view endEditing:YES];
	self.type = picked;
	[tableView reloadData];
}

#pragma mark - saving

- (NSString *)trimmed:(UITextField *)field {
	return [field.text stringByTrimmingCharactersInSet:
				   [NSCharacterSet whitespaceAndNewlineCharacterSet]]
		?: @"";
}

- (void)complain:(NSString *)message field:(UITextField *)field {
	UIAlertView *alert = [UIAlertView alloc];
	alert = [alert initWithTitle:TGStr_SocksProxySetup_Title() message:message
						delegate:nil
			   cancelButtonTitle:TGStr_Common_OK()
			   otherButtonTitles:nil];
	[alert show];
	[field becomeFirstResponder];
}

- (NSDictionary *)proxyFromForm {
	NSString *server = [self trimmed:self.serverField];
	if (!server.length) {
		[self complain:TGStr_SocksProxySetup_ErrorNoServer() field:self.serverField];
		return nil;
	}
	NSInteger port = [[self trimmed:self.portField] integerValue];
	if (port <= 0 || port > 65535) {
		[self complain:TGStr_SocksProxySetup_ErrorInvalidPort() field:self.portField];
		return nil;
	}

	NSMutableDictionary *proxy = [NSMutableDictionary dictionary];
	proxy[@"server"] = server;
	proxy[@"port"] = [NSNumber numberWithInteger:port];
	proxy[@"type"] = self.type;

	if ([self isMtproto]) {
		NSString *secret = [self trimmed:self.secretField];
		if (!secret.length) {
			[self complain:TGStr_SocksProxySetup_ErrorNoSecret() field:self.secretField];
			return nil;
		}
		proxy[@"secret"] = secret;
	} else {
		NSString *username = [self trimmed:self.usernameField];
		NSString *password = self.passwordField.text ?: @"";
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
	self.navigationItem.rightBarButtonItem.customView.userInteractionEnabled = NO;
	[self storeProxy:proxy];
}

- (void)storeProxy:(NSDictionary *)proxy {
	__weak typeof(self) weakSelf = self;
	void (^done)(NSDictionary *, NSString *) = ^(NSDictionary *stored, NSString *errorMessage) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.saving = NO;
		strongSelf.navigationItem.rightBarButtonItem.customView.userInteractionEnabled = YES;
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
