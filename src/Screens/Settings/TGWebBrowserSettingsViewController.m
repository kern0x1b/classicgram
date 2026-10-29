#import "TGWebBrowserSettingsViewController.h"
#import "TGClient+AppSettings.h"
#import "TGWebBrowserSettingsDataSource.h"
#import "TGWebBrowserSettingsScreen.h"

@interface TGWebBrowserSettingsViewController ()
@property (nonatomic, strong) id settingsChangedObserverToken;
@end

@implementation TGWebBrowserSettingsViewController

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
