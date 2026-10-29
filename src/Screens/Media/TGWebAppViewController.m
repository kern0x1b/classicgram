#import "TGWebAppViewController.h"
#import "TGWebAppBridge.h"
#import "TGClient+WebApps.h"
#import "TDLib.h"
#import "TGFriendlyError.h"
#import "TGIcons.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTheme.h"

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

static BOOL TGWebAppIsPolicyCancel(NSError *error) {
	return error.code == NSURLErrorCancelled || [error.domain isEqualToString:@"WebKitErrorDomain"];
}

@interface TGWebAppViewController ()
@property (nonatomic, copy) NSString *urlString;
@property (nonatomic, assign) int64_t launchId;
@property (nonatomic, strong) UIWebView *webView;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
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

+ (TDThemeParameters *)themeParameters {
	TGTheme *theme = [TGTheme shared];
	int32_t background = TGWebAppThemeValue([theme listBackgroundColour]);
	int32_t accent = TGWebAppThemeValue([theme accentColour]);
	return [[TDThemeParameters alloc] initWithBackgroundColor:background
									 secondaryBackgroundColor:background
										headerBackgroundColor:TGWebAppThemeValue([theme barColour])
									 bottomBarBackgroundColor:TGWebAppThemeValue([theme inputBarColour])
									   sectionBackgroundColor:background
										sectionSeparatorColor:TGWebAppThemeValue([theme groupedSeparatorColour])
													textColor:TGWebAppThemeValue([theme primaryTextColour])
											  accentTextColor:accent
									   sectionHeaderTextColor:TGWebAppThemeValue([theme groupedTitleColour])
											subtitleTextColor:TGWebAppThemeValue([theme secondaryTextColour])
										 destructiveTextColor:TGWebAppThemeValue([theme groupedDestructiveColour])
													hintColor:TGWebAppThemeValue([theme cellDetailColour])
													linkColor:accent
												  buttonColor:accent
											  buttonTextColor:0xFFFFFF];
}

+ (void)presentURLString:(NSString *)urlString
				launchId:(int64_t)launchId
	  fromViewController:(UIViewController *)presenter {
	TGWebAppViewController *controller = [[TGWebAppViewController alloc] initWithURLString:urlString launchId:launchId];
	UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:controller];
	[presenter presentModalViewController:nav animated:YES];
}

- (void)viewDidLoad {
	[super viewDidLoad];
	TGTheme *theme = [TGTheme shared];
	[theme styleNavigationBar:self.navigationController.navigationBar];
	self.title = [NSURL URLWithString:self.urlString].host ?: @"";
	self.view.backgroundColor = [theme listBackgroundColour];
	if ([self respondsToSelector:@selector(setEdgesForExtendedLayout:)])
		self.edgesForExtendedLayout = UIRectEdgeNone;

	self.navigationItem.leftBarButtonItem = [TGIcons headerBarButtonItemWithTitle:TGStr_Common_Done() bold:YES
										   target:self
										   action:@selector(closeTapped)];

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

- (void)closeTapped {
	if (self.closed)
		return;
	self.closed = YES;
	if (self.launchId)
		[[TGClient shared] closeWebAppLaunch:self.launchId];
	[self dismissModalViewControllerAnimated:YES];
}

- (void)handleEvent:(NSDictionary *)event {
	switch ([TGWebAppBridge actionForEvent:event]) {
		case TGWebAppBridgeActionClose:
			[self closeTapped];
			break;
		case TGWebAppBridgeActionOpenLink:
			[[UIApplication sharedApplication] openURL:[TGWebAppBridge linkURLForEvent:event]];
			break;
		case TGWebAppBridgeActionUnsupported:
			break;
	}
}

- (BOOL)webView:(UIWebView *)webView
	shouldStartLoadWithRequest:(NSURLRequest *)request
				navigationType:(UIWebViewNavigationType)navigationType {
	NSDictionary *event = [TGWebAppBridge eventFromURL:request.URL];
	if (event) {
		[self handleEvent:event];
		return NO;
	}
	NSString *scheme = request.URL.scheme.lowercaseString;
	if ([scheme isEqualToString:@"http"] || [scheme isEqualToString:@"https"])
		return YES;
	if (request.URL && navigationType == UIWebViewNavigationTypeLinkClicked)
		[[UIApplication sharedApplication] openURL:request.URL];
	return NO;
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
	UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@""
													message:TGFriendlyErrorText(error.localizedDescription, TGStr_Login_UnknownError())
												   delegate:nil
										  cancelButtonTitle:TGStr_Common_Done()
										  otherButtonTitles:nil];
	[alert show];
}

@end
