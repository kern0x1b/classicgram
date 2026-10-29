#import "TGStorageViewController.h"
#import "TGStorageDataSource.h"
#import "TGStorageScreen.h"
#import "TGStorageInternal.h"
#import "TGTheme.h"

@implementation TGStorageViewController

- (void)viewDidLoad {
	[super viewDidLoad];
	[self.source reload];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
	[self.source appear];
}

@end
