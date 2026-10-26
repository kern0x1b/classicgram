#import "TGPrivacyViewController.h"
#import "TGPrivacyViewControllerInternal.h"
#import "TGBlockedUsersDataSource.h"
#import "TGBlockedUsersScreen.h"
#import "TGClient+Privacy.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGBlockedListPaging.h"
#import "TGPrivacyContactPickerViewController.h"

static const NSInteger kBlockedUsersPageSize = 100;

@interface TGBlockedUsersViewController ()
@property (nonatomic, strong) TGBlockedUsersDataSource *source;
@property (nonatomic, assign) NSInteger loadedOffset;
@property (nonatomic, assign) BOOL loadingMore;
@property (nonatomic, assign) BOOL exhausted;
@property (nonatomic, assign) NSUInteger loadGeneration;
@property (nonatomic, strong) id userBlockedStateObserverToken;
@end

@implementation TGBlockedUsersViewController

- (instancetype)init {
	TGBlockedUsersDataSource *source = [[TGBlockedUsersDataSource alloc] init];
	source.senders = [NSMutableArray array];
	self = [super initWithBuilder:^{ return TGBlockedUsersScreenBuild(source); } style:TGBlockedUsersScreenStyle()];
	if (self) {
		self.source = source;
		__weak typeof(self) weakSelf = self;
		source.onAdd = ^{
			[weakSelf addTapped];
		};
		source.onLoadMore = ^{
			[weakSelf loadMoreBlockedSenders];
		};
		source.onUnblock = ^(NSDictionary *sender) {
			[weakSelf unblockSender:sender];
		};
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self reload];
	__weak typeof(self) weakSelf = self;
	self.userBlockedStateObserverToken = [[NSNotificationCenter defaultCenter]
		addObserverForName:TGUserBlockedStateDidChangeNotification
					object:nil
					 queue:[NSOperationQueue mainQueue]
				usingBlock:^(NSNotification *note) {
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

- (void)addTapped {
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
		[[TGClient shared] setUser:[userId longLongValue] blocked:YES completion:^(BOOL ok) {
			if (!ok)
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
	self.loadingMore = NO;
	self.exhausted = NO;
	self.source.loadFailed = NO;
	self.loadedOffset = 0;
	self.loadGeneration++;
	NSUInteger generation = self.loadGeneration;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] blockedSendersFromOffset:0 limit:kBlockedUsersPageSize
									 completion:^(NSArray *senders, NSInteger total) {
										 __strong typeof(weakSelf) strongSelf = weakSelf;
										 if (!strongSelf || strongSelf.loadGeneration != generation)
											 return;
										 if (![senders isKindOfClass:[NSArray class]]) {
											 strongSelf.source.loadFailed = YES;
											 [strongSelf refreshScreen];
											 return;
										 }
										 strongSelf.source.loaded = YES;
										 strongSelf.source.loadFailed = NO;
										 [strongSelf.source.senders removeAllObjects];
										 [strongSelf.source.senders addObjectsFromArray:senders];
										 NSInteger fetchedCount = (NSInteger)senders.count;
										 strongSelf.loadedOffset = fetchedCount;
										 strongSelf.exhausted = TGBlockedListIsExhausted(fetchedCount,
											 kBlockedUsersPageSize, strongSelf.loadedOffset, total);
										 strongSelf.source.canLoadMore = !strongSelf.exhausted && strongSelf.source.senders.count > 0;
										 [strongSelf refreshScreen];
									 }];
}

- (void)loadMoreBlockedSenders {
	if (self.loadingMore || self.exhausted || self.source.senders.count == 0)
		return;
	self.loadingMore = YES;
	NSUInteger generation = self.loadGeneration;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] blockedSendersFromOffset:self.loadedOffset limit:kBlockedUsersPageSize
									 completion:^(NSArray *senders, NSInteger total) {
										 __strong typeof(weakSelf) strongSelf = weakSelf;
										 if (!strongSelf || strongSelf.loadGeneration != generation)
											 return;
										 strongSelf.loadingMore = NO;
										 if ([senders isKindOfClass:[NSArray class]]) {
											 NSInteger fetchedCount = (NSInteger)senders.count;
											 strongSelf.loadedOffset += fetchedCount;
											 strongSelf.exhausted = TGBlockedListIsExhausted(fetchedCount,
												 kBlockedUsersPageSize, strongSelf.loadedOffset, total);
											 strongSelf.source.canLoadMore = !strongSelf.exhausted;
											 [strongSelf.source.senders addObjectsFromArray:senders];
										 }
										 [strongSelf refreshScreen];
									 }];
}

- (void)unblockSender:(NSDictionary *)sender {
	self.loadedOffset = MAX(0, self.loadedOffset - 1);
	id senderId = sender[@"id"];
	BOOL isChat = [sender[@"isChat"] boolValue];
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] setSender:[senderId longLongValue] isChat:isChat blocked:NO completion:^(BOOL ok) {
		if (ok)
			return;
		TGPrivacyComplain(TGStr_BlockedUsers_CouldNotBeUnblocked());
		[weakSelf reload];
	}];
}

@end
