#import "TGWebBrowserSettingsViewController.h"
#import "TGClient+AppSettings.h"
#import "TGWebBrowserSettingsDataSource.h"
#import "TGWebBrowserSettingsScreen.h"

@interface TGWebBrowserSettingsViewController ()
@property (nonatomic, strong) TGWebBrowserSettingsDataSource *source;
@property (nonatomic, strong) id settingsChangedObserverToken;
@end

@implementation TGWebBrowserSettingsViewController

- (instancetype)init {
	TGWebBrowserSettingsDataSource *source = [[TGWebBrowserSettingsDataSource alloc] init];
	self = [super initWithScreen:TGWebBrowserSettingsScreenBuild(source)];
	if (self) {
		self.source = source;
		source.controller = self;
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	__weak typeof(self) weakSelf = self;
	self.settingsChangedObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGWebBrowserSettingsDidChangeNotification
					object:nil
					 queue:nil
				usingBlock:^(NSNotification *note) {
					__strong typeof(weakSelf) strongSelf = weakSelf;
					if (!strongSelf)
						return;
					[strongSelf reloadWithScreen:TGWebBrowserSettingsScreenBuild(strongSelf.source)];
				}];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[self reloadWithScreen:TGWebBrowserSettingsScreenBuild(self.source)];
}

- (void)dealloc {
	[[NSNotificationCenter defaultCenter] removeObserver:self];
	if (self.settingsChangedObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.settingsChangedObserverToken];
}

@end
