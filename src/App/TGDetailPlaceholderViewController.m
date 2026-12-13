#import "TGDetailPlaceholderViewController.h"
#import "TGClient.h"
#import "TGNotificationCatalog.h"
#import "TGDevice.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGTheme.h"
#import "TGCapabilities.h"

@implementation TGDetailPlaceholderViewController

- (void)loadView {
	[super loadView];

	UIImageView *wallpaperView = [[UIImageView alloc] initWithFrame:self.view.bounds];
	wallpaperView.contentMode = UIViewContentModeScaleAspectFill;
	wallpaperView.clipsToBounds = YES;
	wallpaperView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	[self.view addSubview:wallpaperView];
	self.wallpaperView = wallpaperView;

	UILabel *label = [[UILabel alloc] initWithFrame:self.view.bounds];
	label.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	label.backgroundColor = [UIColor clearColor];
	label.textAlignment = NSTextAlignmentCenter;
	label.numberOfLines = 0;
	label.font = [UIFont systemFontOfSize:22];
	label.text = TGStr_ChatList_StartMessaging();
	[self.view addSubview:label];
	self.emptyLabel = label;

	[self applyTheme];
}

- (void)viewDidLoad {
	[super viewDidLoad];
	__weak typeof(self) weakSelf = self;
	self.themeObserver = [TGThemeChanged observeOnMainQueue:^{
		[weakSelf applyTheme];
	}];
}

- (void)dealloc {
	if (self.themeObserver)
		[[NSNotificationCenter defaultCenter] removeObserver:self.themeObserver];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[self applyTheme];
}

- (void)viewDidAppear:(BOOL)animated {
	[super viewDidAppear:animated];
	[self applyTheme];
}

- (void)applyTheme {
	TGTheme *theme = [TGTheme shared];
	[theme restyleNavigationBar:self.navigationController.navigationBar];

	self.view.backgroundColor = [theme chatBackgroundColour];
	self.wallpaperView.image = [TGCapabilities canShowWallpaper] ? [theme wallpaper] : nil;
	self.emptyLabel.textColor = [UIColor colorWithWhite:0.55f alpha:1.0f];
	self.emptyLabel.shadowColor = [UIColor colorWithWhite:1.0f alpha:0.7f];
	self.emptyLabel.shadowOffset = CGSizeMake(0, 1);
}

@end
