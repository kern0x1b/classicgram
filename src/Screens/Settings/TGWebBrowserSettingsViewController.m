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
	self = [super initWithBuilder:^{ return TGWebBrowserSettingsScreenBuild(source); } style:TGWebBrowserSettingsScreenStyle()];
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
					[strongSelf refreshScreen];
				}];
}

- (void)dealloc {
	[[NSNotificationCenter defaultCenter] removeObserver:self];
	if (self.settingsChangedObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:self.settingsChangedObserverToken];
}

@end
