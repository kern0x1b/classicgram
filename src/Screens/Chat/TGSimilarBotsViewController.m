#import "TGSimilarBotsViewController.h"
#import "TDError.h"
#import "TGSimilarBotsDataSource.h"
#import "TGSimilarBotsScreen.h"
#import "TGClient.h"
#import "TGClient+Bots.h"

@interface TGSimilarBotsViewController ()
@property (nonatomic, strong) TGSimilarBotsDataSource *source;
@end

@implementation TGSimilarBotsViewController

- (instancetype)init {
	TGSimilarBotsDataSource *source = [[TGSimilarBotsDataSource alloc] init];
	self = [super initWithBuilder:^{ return TGSimilarBotsScreenBuild(source); } style:TGSimilarBotsScreenStyle()];
	if (self) {
		self.source = source;
		__weak typeof(self) weakSelf = self;
		source.onPick = ^(NSDictionary *bot) {
			[weakSelf pickBot:bot];
		};
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self load];
}

- (void)load {
	if (self.source.isLoading || !self.botUserId)
		return;
	self.source.loading = YES;
	self.source.loadFailed = NO;
	[self refreshScreen];
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] similarBotsFor:self.botUserId completion:^(NSArray *bots, NSInteger total, TDError *error) {
		TGSimilarBotsViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.source.loading = NO;
		strongSelf.source.loadFailed = error != nil;
		strongSelf.source.bots = error ? @[] : bots;
		strongSelf.source.total = total;
		[strongSelf refreshScreen];
	}];
}

- (void)pickBot:(NSDictionary *)bot {
	void (^pick)(NSDictionary *) = self.onPick;
	[self.navigationController popViewControllerAnimated:YES];
	if (pick)
		pick(bot);
}

@end
