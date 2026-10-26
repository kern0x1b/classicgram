#import "TGConnectedWebsitesViewController.h"
#import "TGConnectedWebsitesDataSource.h"
#import "TGConnectedWebsitesScreen.h"
#import "TGClient+Privacy.h"
#import "TGPrivacyViewControllerInternal.h"
#import "TGStrings.h"

@interface TGConnectedWebsitesViewController ()
@property (nonatomic, strong) TGConnectedWebsitesDataSource *source;
@property (nonatomic, assign) NSUInteger loadGeneration;
@end

@implementation TGConnectedWebsitesViewController

- (instancetype)init {
	TGConnectedWebsitesDataSource *source = [[TGConnectedWebsitesDataSource alloc] init];
	self = [super initWithBuilder:^{ return TGConnectedWebsitesScreenBuild(source); } style:TGConnectedWebsitesScreenStyle()];
	if (self) {
		self.source = source;
		__weak TGConnectedWebsitesViewController *weakSelf = self;
		source.onRemove = ^(NSDictionary *site) {
			[weakSelf disconnectSite:site];
		};
		source.onDisconnectAll = ^(void (^completion)(BOOL success)) {
			[weakSelf disconnectAllWithCompletion:completion];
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
	[[TGClient shared] connectedWebsitesWithCompletion:^(NSArray *websites, BOOL failed) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || strongSelf.loadGeneration != generation)
			return;
		strongSelf.source.loaded = YES;
		strongSelf.source.loadFailed = failed;
		strongSelf.source.websites = [websites isKindOfClass:[NSArray class]] ? websites : @[];
		[strongSelf refreshScreen];
	}];
}

- (void)disconnectSite:(NSDictionary *)site {
	id siteId = site[@"id"];
	if (![siteId isKindOfClass:[NSNumber class]])
		return;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] disconnectWebsite:[siteId longLongValue] completion:^(BOOL ok) {
		if (!ok)
			TGPrivacyComplain(TGStr_AuthSessions_WebsiteDisconnectFailed());
		[weakSelf reload];
	}];
}

- (void)disconnectAllWithCompletion:(void (^)(BOOL success))completion {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] disconnectAllWebsitesWithCompletion:^(BOOL ok) {
		[weakSelf reload];
		completion(ok);
	}];
}

@end
