#import "TDError.h"
#import "TGChatManagementService.h"
#import "TDChatInviteLinkMember.h"
#import "TGProfileLinkJoinsController.h"
#import "TGLinkJoinsListBridge.h"
#import "TGLinkJoinsModels.h"
#import "TGContactsService.h"
#import "TGInviteLinkService.h"
#import "TGProfileViewController.h"
#import "TGJoinedMemberPageMerge.h"
#import "TGLinkJoinHeader.h"

static const NSInteger kJoinsPageLimit = 50;

@interface TGProfileLinkJoinsController () <TGLinkJoinsListHandler>
@property (nonatomic, strong) TGLinkJoinsListBridge *list;
@property (nonatomic, assign) NSInteger total;
@property (nonatomic, assign) BOOL exhausted;
@property (nonatomic, assign) BOOL loadingMore;
@end

@implementation TGProfileLinkJoinsController

- (instancetype)init {
	TGLinkJoinsListBridge *list = [[TGLinkJoinsListBridge alloc] init];
	self = [super initWithBridge:list];
	if (self) {
		self.list = list;
		list.handler = self;
	}
	return self;
}

- (void)fetchPageAfter:(TDChatInviteLinkMember *)last completion:(void (^)(NSArray<TDChatInviteLinkMember *> *page, NSError *error))completion {
	[TGChatManagementService membersJoinedViaInviteLink:self.link
											inChat:self.chatId
									   afterMember:last
											 limit:kJoinsPageLimit
										completion:^(NSArray<TDChatInviteLinkMember *> *members, NSInteger total, TDError *error) {
											if (error) {
												completion(nil, [NSError errorWithDomain:@"TGProfileLinkJoins" code:error.code userInfo:nil]);
												return;
											}
											self.total = total;
											completion(members, nil);
										}];
}

- (void)loadModelsWithCompletion:(void (^)(TGLinkJoinsModels *container, NSError *error))completion {
	if (!self.chatId || !self.link.length) {
		completion(nil, [NSError errorWithDomain:@"TGProfileLinkJoins" code:0 userInfo:nil]);
		return;
	}
	[self fetchPageAfter:nil completion:^(NSArray<TDChatInviteLinkMember *> *page, NSError *error) {
		if (error) {
			completion(nil, error);
			return;
		}
		NSArray *merged = TGJoinedMembersWithPageAppended(@[], page);
		self.exhausted = merged == nil;
		TGLinkJoinsModels *container = [[TGLinkJoinsModels alloc] init];
		container.models = merged ?: @[];
		completion(container, nil);
	}];
}

- (void)loadMore {
	if (self.loadingMore || self.exhausted || !self.list.loaded)
		return;
	self.loadingMore = YES;
	NSArray *existing = self.list.models ?: @[];
	__weak typeof(self) weakSelf = self;
	[self fetchPageAfter:existing.lastObject completion:^(NSArray<TDChatInviteLinkMember *> *page, NSError *error) {
		TGProfileLinkJoinsController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		strongSelf.loadingMore = NO;
		if (error) {
			[strongSelf refreshScreen];
			return;
		}
		NSArray *merged = TGJoinedMembersWithPageAppended(strongSelf.list.models, page);
		if (!merged)
			strongSelf.exhausted = YES;
		else
			strongSelf.list.models = merged;
		[strongSelf refreshScreen];
	}];
}

- (BOOL)hasMore {
	return !self.exhausted;
}

- (NSString *)headerText {
	return TGLinkJoinHeaderText(self.list.loaded && !self.list.loadFailed, self.list.models.count, self.total);
}

- (void)selectModel:(TDChatInviteLinkMember *)member {
	int64_t userId = member.userId;
	if (!userId)
		return;
	NSString *name = [TGContactsService nameForUserId:userId];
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
