#import "TGSessionsViewController.h"
#import "TGSessionsDataSource.h"
#import "TGSessionsScreen.h"
#import "TGTheme.h"

@implementation TGSessionsViewController

- (void)viewDidLoad {
	[super viewDidLoad];
	[self.source reload];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
	[self.source appear];
}

- (void)viewWillDisappear:(BOOL)animated {
	[super viewWillDisappear:animated];
	[self.source disappear];
}

@end
