#import "TDError.h"
#import "TDChatInviteLinkMember.h"
#import "TGProfileLinkJoinsController.h"
#import "TGLinkJoinsDataSource.h"
#import "TGLinkJoinsScreen.h"
#import "TGClient.h"
#import "TGClient+Groups.h"
#import "TGContactsService.h"
#import "TGClient+ChatManagement.h"
#import "TGClient+ChatState.h"
#import "TGInviteLinkService.h"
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
		source.onOpen = ^(TDChatInviteLinkMember *member) {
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
	TDChatInviteLinkMember *last = self.source.members.lastObject;
	NSInteger generation = self.joinsGeneration;
	__weak typeof(self) weakSelf = self;
	[TGInviteLinkService membersJoinedViaInviteLink:self.link
										   inChat:self.chatId
									  afterMember:last
											limit:kJoinsPageLimit
									   completion:^(NSArray<TDChatInviteLinkMember *> *members, NSInteger total, TDError *error) {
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

- (void)openMember:(TDChatInviteLinkMember *)member {
	int64_t userId = member.userId;
	if (!userId)
		return;
	NSString *name = [[TGClient shared] nameForUserId:userId] ?: @"";
	UINavigationController *navigation = self.navigationController;
	if (!navigation)
		return;
	[TGContactsService privateChatWithUser:userId completion:^(int64_t chatId, TDError *error) {
		[TGProfileViewController showProfileForChatId:chatId
											   userId:userId
												title:name
										 inNavigation:navigation];
	}];
}

@end
