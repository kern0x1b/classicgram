#import "TGSessionDetailViewController.h"
#import "TGSessionDetailDataSource.h"
#import "TGSessionDetailScreen.h"
#import "TGTheme.h"
#import "TDSession.h"

@interface TGSessionDetailViewController ()

@property (nonatomic, strong) TGSessionDetailDataSource *source;

@end

@implementation TGSessionDetailViewController

- (instancetype)initWithSession:(TDSession *)session {
	TGSessionDetailDataSource *source = [[TGSessionDetailDataSource alloc] initWithSession:session];
	self = [super initWithBuilder:^{ return TGSessionDetailScreenBuild(source); } style:TGSessionDetailScreenStyle()];
	if (self) {
		self.source = source;
		source.controller = self;
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	UISwipeGestureRecognizer *back = [[UISwipeGestureRecognizer alloc]
		initWithTarget:self
				action:@selector(performSwipeBack)];
	back.direction = UISwipeGestureRecognizerDirectionRight;
	[self.tableView addGestureRecognizer:back];
	[self.source reload];
}

- (void)performSwipeBack {
	if (self.navigationController.viewControllers.count > 1)
		[self.navigationController popViewControllerAnimated:YES];
}

- (void)viewWillAppear:(BOOL)animated {
	[super viewWillAppear:animated];
	[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

- (void)viewWillDisappear:(BOOL)animated {
	[super viewWillDisappear:animated];
	[self.source dismissSheet];
}

@end
