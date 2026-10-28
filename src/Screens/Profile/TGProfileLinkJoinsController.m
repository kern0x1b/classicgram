#import "TDError.h"
#import "TGProfileLinkJoinsController.h"
#import "TGLinkJoinsDataSource.h"
#import "TGLinkJoinsScreen.h"
#import "TGClient.h"
#import "TGClient+Contacts.h"
#import "TGClient+Groups.h"
#import "TGClient+ChatManagement.h"
#import "TGProfileViewController.h"
#import "TGProfileViewControllerInternal.h"
#import "TGJoinedMemberPageMerge.h"

static const NSInteger kJoinsPageLimit = 50;

@interface TGProfileLinkJoinsController ()
@property (nonatomic, strong) TGLinkJoinsDataSource *source;
@property (nonatomic, assign) BOOL loadingMore;
@property (nonatomic, assign) NSInteger joinsGeneration;
@end

@implementation TGProfileLinkJoinsController

- (instancetype)init {
	TGLinkJoinsDataSource *source = [[TGLinkJoinsDataSource alloc] init];
	source.members = @[];
	self = [super initWithBuilder:^{ return TGLinkJoinsScreenBuild(source); } style:TGLinkJoinsScreenStyle()];
	if (self) {
		self.source = source;
		__weak typeof(self) weakSelf = self;
		source.onLoadMore = ^{
			[weakSelf loadMoreJoins];
		};
		source.onOpen = ^(NSDictionary *member) {
			[weakSelf openMember:member];
		};
	}
	return self;
}

- (void)viewDidLoad {
	[super viewDidLoad];
	[self reload];
}

- (void)reload {
	self.joinsGeneration++;
	self.loadingMore = NO;
	self.source.members = @[];
	self.source.exhausted = NO;
	if (!self.chatId || !self.link.length) {
		self.source.loaded = YES;
		[self refreshScreen];
		return;
	}
	[self loadMoreJoins];
}

- (void)loadMoreJoins {
	if (self.loadingMore || self.source.exhausted || !self.link.length)
		return;
	self.loadingMore = YES;
	NSDictionary *last = [self.source.members lastObject];
	int64_t afterUserId = [last[@"userId"] isKindOfClass:[NSNumber class]]
		? [last[@"userId"] longLongValue]
		: 0;
	NSInteger afterJoinDate = [last[@"date"] isKindOfClass:[NSNumber class]]
		? [last[@"date"] integerValue]
		: 0;
	NSInteger generation = self.joinsGeneration;
	__weak typeof(self) weakSelf = self;
	[[TGClient shared] membersJoinedViaInviteLink:self.link
										   inChat:self.chatId
									  afterUserId:afterUserId
									afterJoinDate:afterJoinDate
											limit:kJoinsPageLimit
									   completion:^(NSArray *members, NSInteger total, TDError *error) {
										   TGProfileLinkJoinsController *strongSelf = weakSelf;
										   if (!strongSelf || strongSelf.joinsGeneration != generation)
											   return;
										   strongSelf.loadingMore = NO;
										   if (error) {
											   [strongSelf refreshScreen];
											   return;
										   }
										   strongSelf.source.loaded = YES;
										   strongSelf.source.total = total;
										   NSArray *merged = TGJoinedMembersWithPageAppended(strongSelf.source.members, members);
										   if (!merged)
											   strongSelf.source.exhausted = YES;
										   else
											   strongSelf.source.members = merged;
										   [strongSelf refreshScreen];
									   }];
}

- (void)openMember:(NSDictionary *)member {
	int64_t userId = TGProfileInt64([member objectForKey:@"userId"]);
	if (!userId)
		return;
	NSString *name = TGProfileText([member objectForKey:@"name"]) ?: @"";
	UINavigationController *navigation = self.navigationController;
	if (!navigation)
		return;
	[[TGClient shared] privateChatWithUser:userId completion:^(int64_t chatId, TDError *error) {
		[TGProfileViewController showProfileForChatId:chatId
											   userId:userId
												title:name
										 inNavigation:navigation];
	}];
}

@end
