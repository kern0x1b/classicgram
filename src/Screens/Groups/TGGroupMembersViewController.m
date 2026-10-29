#import "TGGroupMembersViewController.h"
#import "TGGroupMembersDataSource.h"
#import "TGGroupMembersScreen.h"
#import "TGPopupMenu.h"
#import "TGTheme.h"

@implementation TGGroupMembersViewController

- (void)viewDidLoad {
	[super viewDidLoad];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
	[self.source startWithMode:self.initialMode];
}

- (void)viewWillDisappear:(BOOL)animated {
	[super viewWillDisappear:animated];
	[TGPopupMenu dismiss];
}

@end
