#import "TGGroupMembersViewController.h"
#import "TGGroupMembersDataSource.h"
#import "TGGroupMembersScreen.h"
#import "TGPopupMenu.h"
#import "TGTheme.h"

@interface TGGroupMembersViewController ()

@property (nonatomic, strong) TGGroupMembersDataSource *source;

@end

@implementation TGGroupMembersViewController

- (instancetype)init {
	TGGroupMembersDataSource *source = [[TGGroupMembersDataSource alloc] init];
	self = [super initWithBuilder:^{ return TGGroupMembersScreenBuild(source); } style:TGGroupMembersScreenStyle()];
	if (self) {
		self.source = source;
		source.controller = self;
	}
	return self;
}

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
