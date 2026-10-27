#import "TGStorageViewController.h"
#import "TGStorageDataSource.h"
#import "TGStorageScreen.h"
#import "TGStorageInternal.h"
#import "TGListBackground.h"
#import "TGTheme.h"

void TGStorageApplyTableBackground(UITableView *tableView) {
	UIView *backdrop = [[UIView alloc] initWithFrame:tableView.bounds];
	backdrop.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
	backdrop.backgroundColor = TGGroupedListBackground();
	tableView.backgroundView = backdrop;
	tableView.backgroundColor = [UIColor clearColor];
	tableView.opaque = NO;
}

@interface TGStorageViewController ()

@property (nonatomic, strong) TGStorageDataSource *source;

@end

@implementation TGStorageViewController

- (instancetype)init {
	TGStorageDataSource *source = [[TGStorageDataSource alloc] init];
	self = [super initWithBuilder:^{ return TGStorageScreenBuild(source); } style:TGStorageScreenStyle()];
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

@end
