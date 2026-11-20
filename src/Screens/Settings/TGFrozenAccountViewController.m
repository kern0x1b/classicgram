#import "TGFrozenAccountViewController.h"
#import "TGNotificationCatalog.h"
#import "TGFrozenAccountDataSource.h"
#import "TGFrozenAccountScreen.h"
#import "TGClient.h"
#import "TGClient+Account.h"
#import "TGIcons.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGSettingsService.h"

@implementation TGFrozenAccountViewController

- (void)viewDidLoad {
	[super viewDidLoad];

	self.navigationItem.leftBarButtonItem = [TGIcons headerBarButtonItemWithTitle:TGStr_Common_Done() bold:YES
									   target:self
									   action:@selector(doneTapped)];

	__weak typeof(self) weakSelf = self;
	self.frozenStateObserverToken = [TGFreezeStateDidChange observe:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf frozenStateChanged];
	}];
}

- (void)dealloc {
	if (_frozenStateObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_frozenStateObserverToken];
}

- (void)frozenStateChanged {
	if (![TGSettingsService isFrozen]) {
		[self dismissViewControllerAnimated:YES completion:nil];
		return;
	}
	[self refreshScreen];
}

- (void)doneTapped {
	[self dismissViewControllerAnimated:YES completion:nil];
}

@end
