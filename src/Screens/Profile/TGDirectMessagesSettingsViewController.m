#import "TGDirectMessagesSettingsViewController.h"
#import "TGDirectMessagesSettingsDataSource.h"
#import "TGDirectMessagesSettingsScreen.h"

@implementation TGDirectMessagesSettingsViewController

- (void)viewDidLoad {
	[super viewDidLoad];
	[self.source loadCommission];
}

@end
