#import "TGSessionsViewController.h"
#import "TGSessionsDataSource.h"
#import "TGSessionsScreen.h"
#import "TGTheme.h"

@interface TGSessionsViewController ()

@property (nonatomic, strong) TGSessionsDataSource *source;

@end

@implementation TGSessionsViewController

- (instancetype)init {
	TGSessionsDataSource *source = [[TGSessionsDataSource alloc] init];
	self = [super initWithBuilder:^{ return TGSessionsScreenBuild(source); } style:TGSessionsScreenStyle()];
	if (self) {
		self.source = source;
		source.controller = self;
	}
	return self;
}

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
