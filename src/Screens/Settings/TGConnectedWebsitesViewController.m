#import "TGConnectedWebsitesViewController.h"
#import "TGConnectedWebsitesDataSource.h"
#import "TGConnectedWebsitesScreen.h"
#import "TGClient+Privacy.h"
#import "TGClient+TDSenders.h"
#import "TGPrivacyViewControllerInternal.h"
#import "TDLib.h"
#import "TGUserDisplayNameStore.h"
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
		source.botNameForUserId = ^(int64_t userId) {
				return [TGUserDisplayNameStore nameForUserId:userId];
			};
			__weak TGConnectedWebsitesViewController *weakSelf = self;
		source.onRemove = ^(TDConnectedWebsite *site) {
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
	[[TGClient shared] connectedWebsitesWithCompletion:^(NSArray<TDConnectedWebsite *> *websites, BOOL failed) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf || strongSelf.loadGeneration != generation)
			return;
		strongSelf.source.loaded = YES;
		strongSelf.source.loadFailed = failed;
		strongSelf.source.websites = websites;
		[strongSelf refreshScreen];
	}];
}

- (void)disconnectSite:(TDConnectedWebsite *)site {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] tdDisconnectWebsiteWithWebsiteId:site.identifier completion:^(TDOk *result, TDError *error) {
		BOOL ok = !error;
		if (!ok)
			TGPrivacyComplain(TGStr_AuthSessions_WebsiteDisconnectFailed());
		[weakSelf reload];
	}];
}

- (void)disconnectAllWithCompletion:(void (^)(BOOL success))completion {
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] tdDisconnectAllWebsitesWithCompletion:^(TDOk *result, TDError *error) {
		BOOL ok = !error;
		[weakSelf reload];
		completion(ok);
	}];
}

@end
