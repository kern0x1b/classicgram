#import "TGFrozenAccountViewController.h"
#import "TGFrozenAccountContent.h"
#import "TGNotificationCatalog.h"
#import "TGSettingsService.h"
#import "TGWebViewController.h"

@interface TGFrozenAccountViewController () <TGFrozenAccountBridge>

@end

@implementation TGFrozenAccountViewController

- (instancetype)init {
	self = [super init];
	if (self)
		self.bridge = self;
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	__weak typeof(self) weakSelf = self;
	self.frozenStateObserverToken = [TGFreezeStateDidChange observe:^{
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf frozenStateChanged];
	}];
}

- (void)dealloc {
	if (_frozenStateObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_frozenStateObserverToken];
}

- (void)frozenStateChanged {
	if (![TGSettingsService isFrozen]) {
		[self dismissViewControllerAnimated:YES completion:nil];
		return;
	}
	[self refreshScreen];
}

- (TGFrozenAccountContent *)content {
	return [[TGFrozenAccountContent alloc] init];
}

- (void)loadWithCompletion:(void (^)(NSError *error))completion {
	if (completion)
		completion(nil);
}

- (long long)deletionDate {
	return [TGSettingsService freezeDeletionDate];
}

- (BOOL)hasAppealLink {
	return [TGSettingsService freezeAppealLink].length > 0;
}

- (void)appealPressed {
	NSString *link = [TGSettingsService freezeAppealLink];
	if (link.length)
		[TGWebViewController openURLString:link fromViewController:self];
}

@end
