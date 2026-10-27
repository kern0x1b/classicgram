#import "TGStarsListViewController.h"
#import "TGStarsListDataSource.h"
#import "TGStarsListScreen.h"
#import "TGStrings.h"
#import "TGTheme.h"

@interface TGStarsListViewController ()

@property (nonatomic, strong) TGStarsListDataSource *source;

@end

@implementation TGStarsListViewController

- (id)initWithTitle:(NSString *)title {
	TGStarsListDataSource *source = [[TGStarsListDataSource alloc] init];
	self = [super initWithBuilder:^{ return TGStarsListScreenBuild(source); } style:TGStarsListScreenStyle()];
	if (self) {
		self.title = title;
		self.rows = [NSMutableArray array];
		self.emptyText = TGStr_Stars_NothingHere();
		self.source = source;
		source.controller = self;
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	if (self.navigationController.navigationBar)
		[[TGTheme shared] styleNavigationBar:self.navigationController.navigationBar];
}

- (void)appendRow:(NSDictionary *)row {
	if (row)
		[self.rows addObject:row];
}

- (void)finishLoadingWithMore:(BOOL)more {
	self.loading = NO;
	self.moreAvailable = more;
	if (self.isViewLoaded)
		[self refreshScreen];
	TGStarsListViewController *mirror = self.mirrorTarget;
	if (mirror && mirror != self) {
		mirror.loading = NO;
		mirror.moreAvailable = more;
		mirror.loadMoreBlock = self.loadMoreBlock;
		if (mirror.isViewLoaded)
			[mirror refreshScreen];
	}
}

@end
