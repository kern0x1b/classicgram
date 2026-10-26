#import "TGHiddenStoriesViewController.h"
#import "TGHiddenStoriesDataSource.h"
#import "TGHiddenStoriesScreen.h"
#import "TGClient.h"
#import "TGClient+Stories.h"
#import "TGStrings.h"
#import "TGAlertView.h"

@interface TGHiddenStoriesViewController ()
@property (nonatomic, strong) TGHiddenStoriesDataSource *source;
@property (nonatomic, assign) NSUInteger loadGeneration;
@end

@implementation TGHiddenStoriesViewController

- (instancetype)init {
	TGHiddenStoriesDataSource *source = [[TGHiddenStoriesDataSource alloc] init];
	source.posters = [NSMutableArray array];
	self = [super initWithBuilder:^{ return TGHiddenStoriesScreenBuild(source); } style:TGHiddenStoriesScreenStyle()];
	if (self) {
		self.source = source;
		__weak typeof(self) weakSelf = self;
		source.onUnhideFailed = ^{
			[weakSelf unhideFailed];
		};
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self reload];
}

- (void)reload {
	self.loadGeneration++;
	NSUInteger generation = self.loadGeneration;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] hiddenStoryPostersWithCompletion:^(NSArray *users) {
		TGHiddenStoriesViewController *strongSelf = weakSelf;
		if (!strongSelf || strongSelf.loadGeneration != generation)
			return;
		strongSelf.source.loaded = YES;
		strongSelf.source.loadFailed = ![users isKindOfClass:[NSArray class]];
		strongSelf.source.posters = [NSMutableArray array];
		if ([users isKindOfClass:[NSArray class]])
			[strongSelf.source.posters addObjectsFromArray:users];
		[strongSelf refreshScreen];
	}];
}

- (void)unhideFailed {
	[self refreshScreen];
	[[[TGAlertView alloc] initWithTitle:nil
								message:TGStr_Toast_CouldNotUnhideStories()
					  cancelButtonTitle:TGStr_Common_OK()
						  okButtonTitle:nil
						completionBlock:nil] show];
}

@end
