#import "TGWebAppViewController.h"
#import "TGWebAppBridge.h"
#import "TGWebAppService.h"
#import "TDLib.h"
#import "TGAlertView.h"
#import "TGFriendlyError.h"
#import "TGIcons.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTheme.h"

static const CGFloat TGWebAppMainButtonBarHeight = 49;

static int32_t TGWebAppThemeValue(UIColor *colour) {
	CGFloat red = 0;
	CGFloat green = 0;
	CGFloat blue = 0;
	CGFloat alpha = 0;
	if (![colour getRed:&red green:&green blue:&blue alpha:&alpha]) {
		[colour getWhite:&red alpha:&alpha];
		green = red;
		blue = red;
	}
	return ((int32_t)(red * 255 + 0.5) << 16) | ((int32_t)(green * 255 + 0.5) << 8) | (int32_t)(blue * 255 + 0.5);
}

static UIColor *TGWebAppColourOf(NSNumber *value) {
	unsigned int rgb = value.unsignedIntValue;
	return [UIColor colorWithRed:((rgb >> 16) & 0xff) / 255.0 green:((rgb >> 8) & 0xff) / 255.0 blue:(rgb & 0xff) / 255.0 alpha:1];
}

static BOOL TGWebAppIsPolicyCancel(NSError *error) {
	return error.code == NSURLErrorCancelled || ([error.domain isEqualToString:@"WebKitErrorDomain"] && (error.code == 102 || error.code == 204));
}

@interface TGWebAppViewController ()
@property (nonatomic, copy) NSString *urlString;
@property (nonatomic, assign) int64_t launchId;
@property (nonatomic, copy) void (^openTelegramLinkHandler)(NSString *urlString);
@property (nonatomic, strong) UIWebView *webView;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@property (nonatomic, strong) UIButton *mainButtonView;
@property (nonatomic, strong) TGWebAppMainButton *mainButton;
@property (nonatomic, assign) BOOL backButtonVisible;
@property (nonatomic, assign) BOOL closed;
@end

@implementation TGWebAppViewController

- (instancetype)initWithURLString:(NSString *)urlString launchId:(int64_t)launchId {
	self = [super init];
	if (self) {
		_urlString = [urlString copy];
		_launchId = launchId;
	}
	return self;
}

+ (NSDictionary *)themeColours {
	TGTheme *theme = [TGTheme shared];
	return @{
		@"bg_color" : @(TGWebAppThemeValue([theme listBackgroundColour])),
		@"secondary_bg_color" : @(TGWebAppThemeValue([theme listBackgroundColour])),
		@"header_bg_color" : @(TGWebAppThemeValue([theme barColour])),
		@"bottom_bar_bg_color" : @(TGWebAppThemeValue([theme inputBarColour])),
		@"section_bg_color" : @(TGWebAppThemeValue([theme listBackgroundColour])),
		@"section_separator_color" : @(TGWebAppThemeValue([theme groupedSeparatorColour])),
		@"text_color" : @(TGWebAppThemeValue([theme primaryTextColour])),
		@"accent_text_color" : @(TGWebAppThemeValue([theme accentColour])),
		@"section_header_text_color" : @(TGWebAppThemeValue([theme groupedTitleColour])),
		@"subtitle_text_color" : @(TGWebAppThemeValue([theme secondaryTextColour])),
		@"destructive_text_color" : @(TGWebAppThemeValue([theme groupedDestructiveColour])),
		@"hint_color" : @(TGWebAppThemeValue([theme cellDetailColour])),
		@"link_color" : @(TGWebAppThemeValue([theme accentColour])),
		@"button_color" : @(TGWebAppThemeValue([theme accentColour])),
		@"button_text_color" : @(0xFFFFFF)
	};
}

+ (TDThemeParameters *)themeParameters {
	NSDictionary *colours = [self themeColours];
	return [[TDThemeParameters alloc] initWithBackgroundColor:[colours[@"bg_color"] intValue]
									 secondaryBackgroundColor:[colours[@"secondary_bg_color"] intValue]
										headerBackgroundColor:[colours[@"header_bg_color"] intValue]
									 bottomBarBackgroundColor:[colours[@"bottom_bar_bg_color"] intValue]
									   sectionBackgroundColor:[colours[@"section_bg_color"] intValue]
										sectionSeparatorColor:[colours[@"section_separator_color"] intValue]
													textColor:[colours[@"text_color"] intValue]
											  accentTextColor:[colours[@"accent_text_color"] intValue]
									   sectionHeaderTextColor:[colours[@"section_header_text_color"] intValue]
											subtitleTextColor:[colours[@"subtitle_text_color"] intValue]
										 destructiveTextColor:[colours[@"destructive_text_color"] intValue]
													hintColor:[colours[@"hint_color"] intValue]
													linkColor:[colours[@"link_color"] intValue]
												  buttonColor:[colours[@"button_color"] intValue]
											  buttonTextColor:[colours[@"button_text_color"] intValue]];
}

+ (void)presentURLString:(NSString *)urlString
				launchId:(int64_t)launchId
	  fromViewController:(UIViewController *)presenter
		openTelegramLink:(void (^)(NSString *urlString))openTelegramLink {
	TGWebAppViewController *controller = [[TGWebAppViewController alloc] initWithURLString:urlString launchId:launchId];
	controller.openTelegramLinkHandler = openTelegramLink;
	UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:controller];
	nav.modalPresentationStyle = UIModalPresentationFullScreen;
	[presenter presentViewController:nav animated:YES completion:nil];
}

- (void)viewDidLoad {
	[super viewDidLoad];
	TGTheme *theme = [TGTheme shared];
	[theme styleNavigationBar:self.navigationController.navigationBar];
	self.title = [NSURL URLWithString:self.urlString].host ?: @"";
	self.view.backgroundColor = [theme listBackgroundColour];
	if ([self respondsToSelector:@selector(setEdgesForExtendedLayout:)])
		self.edgesForExtendedLayout = UIRectEdgeNone;

	[self applyNavigationItems];

	self.webView = [[UIWebView alloc] initWithFrame:self.view.bounds];
	self.webView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	self.webView.delegate = self;
	[self.view addSubview:self.webView];

	self.spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleGray];
	self.spinner.center = CGPointMake(self.view.bounds.size.width / 2, self.view.bounds.size.height / 2);
	self.spinner.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin | UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
	[self.view addSubview:self.spinner];

	NSURL *url = [NSURL URLWithString:self.urlString ?: @""];
	if (url)
		[self.webView loadRequest:[NSURLRequest requestWithURL:url]];
}

- (void)viewDidLayoutSubviews {
	[super viewDidLayoutSubviews];
	[self layoutViews];
}

- (void)layoutViews {
	CGRect bounds = self.view.bounds;
	CGFloat bar = self.mainButton.visible ? TGWebAppMainButtonBarHeight : 0;
	self.webView.frame = CGRectMake(0, 0, CGRectGetWidth(bounds), CGRectGetHeight(bounds) - bar);
	self.mainButtonView.frame = CGRectMake(0, CGRectGetHeight(bounds) - bar, CGRectGetWidth(bounds), bar);
}

- (void)applyNavigationItems {
	UIBarButtonItem *done = [TGIcons headerBarButtonItemWithTitle:TGStr_Common_Done() bold:YES
														   target:self
														   action:@selector(closeTapped)];
	if (!self.backButtonVisible) {
		self.navigationItem.leftBarButtonItem = done;
		self.navigationItem.rightBarButtonItem = nil;
		return;
	}
	self.navigationItem.leftBarButtonItem = [TGIcons headerBarButtonItemWithTitle:TGStr_Common_Back() bold:NO
																		   target:self
																		   action:@selector(backTapped)];
	self.navigationItem.rightBarButtonItem = done;
}

- (void)applyMainButton {
	if (!self.mainButtonView) {
		self.mainButtonView = [UIButton buttonWithType:UIButtonTypeCustom];
		self.mainButtonView.titleLabel.font = [UIFont boldSystemFontOfSize:17];
		[self.mainButtonView addTarget:self action:@selector(mainButtonTapped) forControlEvents:UIControlEventTouchUpInside];
		[self.view addSubview:self.mainButtonView];
	}
	TGWebAppMainButton *button = self.mainButton;
	self.mainButtonView.hidden = !button.visible;
	self.mainButtonView.enabled = button.active && !button.progress;
	self.mainButtonView.backgroundColor = button.colour ? TGWebAppColourOf(button.colour) : [[TGTheme shared] accentColour];
	[self.mainButtonView setTitleColor:(button.textColour ? TGWebAppColourOf(button.textColour) : [UIColor whiteColor]) forState:UIControlStateNormal];
	[self.mainButtonView setTitle:button.text forState:UIControlStateNormal];
	[self layoutViews];
}

- (void)runScript:(NSString *)script {
	[self.webView stringByEvaluatingJavaScriptFromString:script];
}

- (void)closeTapped {
	if (self.closed)
		return;
	self.closed = YES;
	if (self.launchId)
		[TGWebAppService closeWebAppLaunch:self.launchId];
	[self dismissViewControllerAnimated:YES completion:nil];
}

- (void)backTapped {
	[self runScript:[TGWebAppBridge receiveScriptForEvent:@"back_button_pressed" payload:@{}]];
}

- (void)mainButtonTapped {
	[self runScript:[TGWebAppBridge receiveScriptForEvent:@"main_button_pressed" payload:@{}]];
}

- (void)openTelegramLink:(NSURL *)link {
	[self closeTapped];
	if (self.openTelegramLinkHandler)
		self.openTelegramLinkHandler(link.absoluteString);
}

- (void)handleEvent:(TGWebAppEvent *)event {
	switch (event.kind) {
		case TGWebAppEventKindUnsupported:
			NSLog(@"TGWebApp: %@ is not supported, or its payload is malformed; the page gets no reply", event.name);
			break;
		case TGWebAppEventKindReady:
			[self.spinner stopAnimating];
			break;
		case TGWebAppEventKindExpand:
		case TGWebAppEventKindRequestViewport:
			[self runScript:[TGWebAppBridge viewportChangedScriptForHeight:self.webView.frame.size.height]];
			break;
		case TGWebAppEventKindClose:
			[self closeTapped];
			break;
		case TGWebAppEventKindOpenLink:
			[[UIApplication sharedApplication] openURL:event.link];
			break;
		case TGWebAppEventKindOpenTgLink:
			[self openTelegramLink:event.telegramLink];
			break;
		case TGWebAppEventKindSetupMainButton:
			self.mainButton = event.mainButton;
			[self applyMainButton];
			break;
		case TGWebAppEventKindSetupBackButton:
			self.backButtonVisible = event.backButtonVisible;
			[self applyNavigationItems];
			break;
		case TGWebAppEventKindRequestTheme:
			[self runScript:[TGWebAppBridge themeChangedScriptForColours:[TGWebAppViewController themeColours]]];
			break;
		case TGWebAppEventKindCosmetic:
			break;
	}
}

- (BOOL)webView:(UIWebView *)webView
	shouldStartLoadWithRequest:(NSURLRequest *)request
				navigationType:(UIWebViewNavigationType)navigationType {
	TGWebAppEvent *event = [TGWebAppBridge eventFromURL:request.URL];
	if (event) {
		[self handleEvent:event];
		return NO;
	}
	return [TGWebAppBridge mayLoadURL:request.URL];
}

- (void)webViewDidStartLoad:(UIWebView *)webView {
	[self.spinner startAnimating];
}

- (void)webViewDidFinishLoad:(UIWebView *)webView {
	[self.spinner stopAnimating];
	[webView stringByEvaluatingJavaScriptFromString:[TGWebAppBridge injectedScript]];
	NSString *title = [webView stringByEvaluatingJavaScriptFromString:@"document.title"];
	if (title.length)
		self.title = title;
}

- (void)webView:(UIWebView *)webView didFailLoadWithError:(NSError *)error {
	[self.spinner stopAnimating];
	if (TGWebAppIsPolicyCancel(error))
		return;
	TGAlertView *alert = [[TGAlertView alloc] initWithTitle:@""
													message:TGFriendlyErrorText(error.localizedDescription, TGStr_Login_UnknownError())
										  cancelButtonTitle:TGStr_Common_Done()
										  otherButtonTitles:nil
											completionBlock:nil];
	[alert show];
}

@end
