#import "TGPrivacyViewController.h"
#import "TGPrivacyViewControllerInternal.h"
#import "TGNotificationCatalog.h"
#import "TGBlockedUsersListBridge.h"
#import "TGBlockedUsersModels.h"
#import "TGPrivacyService.h"
#import "TDError.h"
#import "TGBlockedSender.h"
#import "TGStrings.h"
#import "TGBlockedListPaging.h"
#import "TGPrivacyContactPickerViewController.h"
#import "TGListLoadFailure.h"

static const NSInteger kBlockedUsersPageSize = 100;

@interface TGBlockedUsersViewController () <TGBlockedUsersListHandler>
@property (nonatomic, strong) TGBlockedUsersListBridge *list;
@property (nonatomic, assign) NSInteger loadedOffset;
@property (nonatomic, assign) BOOL loadingMore;
@property (nonatomic, assign) BOOL exhausted;
@property (nonatomic, assign) BOOL moreAvailable;
@property (nonatomic, assign) BOOL loadMoreFailed;
@property (nonatomic, assign) NSUInteger loadGeneration;
@property (nonatomic, strong) id userBlockedStateObserverToken;
@end

@implementation TGBlockedUsersViewController

- (instancetype)init {
	TGBlockedUsersListBridge *list = [[TGBlockedUsersListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	__weak typeof(self) weakSelf = self;
	self.userBlockedStateObserverToken = [TGUserBlockedStateDidChange observeOnMainQueue:^(TGUserBlockedStateDidChangePayload *payload) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (!strongSelf)
			return;
		[strongSelf reload];
	}];
}

- (void)dealloc {
	if (_userBlockedStateObserverToken)
		[[NSNotificationCenter defaultCenter] removeObserver:_userBlockedStateObserverToken];
}

- (void)addSender {
	__weak typeof(self) weakSelf = self;
	TGPrivacyContactPickerViewController *picker = [TGPrivacyContactPickerViewController alloc];
	picker = [picker initWithTitle:TGStr_Conversation_BlockUser()
						  selected:nil
						completion:^(NSArray *userIds) {
							[weakSelf blockUsers:userIds];
						}];
	[self.navigationController pushViewController:picker animated:YES];
}

- (void)blockUsers:(NSArray *)userIds {
	if (![userIds isKindOfClass:[NSArray class]] || !userIds.count)
		return;
	__weak typeof(self) weakSelf = self;
	__block NSInteger outstanding = (NSInteger)userIds.count;
	__block BOOL anyFailed = NO;
	for (NSNumber *userId in userIds) {
		if (![userId isKindOfClass:[NSNumber class]]) {
			outstanding--;
			continue;
		}
		[TGPrivacyService setUser:[userId longLongValue] blocked:YES completion:^(TDError *error) {
			if (error)
				anyFailed = YES;
			if (--outstanding > 0)
				return;
			if (anyFailed)
				TGPrivacyComplain(TGStr_BlockedUsers_NotEveryoneCouldBeBlocked());
			[weakSelf reload];
		}];
	}
	if (outstanding <= 0)
		[self reload];
}

- (void)reload {
	self.list.loadFailed = NO;
	self.loadMoreFailed = NO;
	__weak typeof(self) weakSelf = self;
	[self.list loadWithCompletion:^(NSError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		if (strongSelf)
			[strongSelf refreshScreen];
	}];
}

- (void)loadModelsWithCompletion:(void (^)(TGBlockedUsersModels *container, NSError *error))completion {
	self.loadingMore = NO;
	self.exhausted = NO;
	self.loadedOffset = 0;
	self.loadGeneration++;
	NSUInteger generation = self.loadGeneration;
	NSArray *existing = self.list.models;
	__weak typeof(self) weakSelf = self;
	[TGPrivacyService blockedSendersFromOffset:0 limit:kBlockedUsersPageSize
									 completion:^(NSArray<TGBlockedSender *> *senders, NSInteger total, TDError *error) {
										 __strong typeof(weakSelf) strongSelf = weakSelf;
										 if (!strongSelf || strongSelf.loadGeneration != generation)
											 return;
										 if (error) {
											 if (existing.count) {
												 TGBlockedUsersModels *container = [[TGBlockedUsersModels alloc] init];
												 container.models = existing;
												 completion(container, nil);
												 return;
											 }
											 TGBlockedUsersModels *container = [[TGBlockedUsersModels alloc] init];
											 container.models = @[];
											 completion(container, [NSError errorWithDomain:@"TGBlockedUsers" code:error.code userInfo:nil]);
											 return;
										 }
										 NSInteger fetchedCount = (NSInteger)senders.count;
										 strongSelf.loadedOffset = fetchedCount;
										 strongSelf.exhausted = TGBlockedListIsExhausted(fetchedCount,
											 kBlockedUsersPageSize, strongSelf.loadedOffset, total);
										 strongSelf.moreAvailable = !strongSelf.exhausted && senders.count > 0;
										 TGBlockedUsersModels *container = [[TGBlockedUsersModels alloc] init];
										 container.models = senders;
										 completion(container, nil);
									 }];
}

- (void)loadMoreSenders {
	if (self.loadingMore || self.exhausted || self.list.models.count == 0)
		return;
	self.loadingMore = YES;
	NSUInteger generation = self.loadGeneration;
	__weak typeof(self) weakSelf = self;
	[TGPrivacyService blockedSendersFromOffset:self.loadedOffset limit:kBlockedUsersPageSize
									 completion:^(NSArray<TGBlockedSender *> *senders, NSInteger total, TDError *error) {
										 __strong typeof(weakSelf) strongSelf = weakSelf;
										 if (!strongSelf || strongSelf.loadGeneration != generation)
											 return;
										 strongSelf.loadingMore = NO;
										 strongSelf.loadMoreFailed = error != nil;
										 if (!error) {
											 NSInteger fetchedCount = (NSInteger)senders.count;
											 strongSelf.loadedOffset += fetchedCount;
											 strongSelf.exhausted = TGBlockedListIsExhausted(fetchedCount,
												 kBlockedUsersPageSize, strongSelf.loadedOffset, total);
											 strongSelf.moreAvailable = !strongSelf.exhausted;
											 NSMutableArray *all = [strongSelf.list.models mutableCopy] ?: [NSMutableArray array];
											 [all addObjectsFromArray:senders];
											 strongSelf.list.models = all;
										 }
										 [strongSelf refreshScreen];
									 }];
}

- (void)retryLoadMore {
	[self loadMoreSenders];
}

- (void)unblockSenderAt:(NSInteger)value {
	NSMutableArray *senders = [self.list.models mutableCopy] ?: [NSMutableArray array];
	if (value < 0 || (NSUInteger)value >= senders.count)
		return;
	TGBlockedSender *sender = senders[(NSUInteger)value];
	[senders removeObjectAtIndex:(NSUInteger)value];
	self.list.models = senders;
	self.loadedOffset = MAX(0, self.loadedOffset - 1);
	__weak typeof(self) weakSelf = self;
	[TGPrivacyService setSender:sender.senderId isChat:sender.isChat blocked:NO completion:^(TDError *error) {
		if (!error)
			return;
		TGPrivacyComplain(TGStr_BlockedUsers_CouldNotBeUnblocked());
		[weakSelf reload];
	}];
}

- (BOOL)loadFailedNotice {
	return TGListShowsLoadFailureNotice(self.list.loadFailed, self.list.models.count) || self.loadMoreFailed;
}

- (BOOL)isLoading {
	return !self.list.loaded && ![self loadFailedNotice];
}

- (BOOL)canLoadMore {
	return self.moreAvailable;
}

@end
