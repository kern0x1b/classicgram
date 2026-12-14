#import "TGInviteLinksViewController.h"
#import "TGInviteLinksViewControllerInternal.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGInviteLinkService.h"

const NSInteger kInviteRequestPageLimit = 50;

@implementation TGInviteLinksViewController (Loading)

- (void)reload {
	if (self.outstanding > 0)
		return;
	self.requestsGeneration++;
	self.outstanding = 5;
	self.failed = NO;
	self.requestsMoreFailed = NO;

	__weak typeof(self) weakSelf = self;
	[TGInviteLinkService canManageInviteLinksInChat:self.chatId completion:^(BOOL canManage, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		strongSelf.canManage = canManage;
		[strongSelf stepFinishedWithFailure:error != nil];
	}];
	[TGInviteLinkService primaryInviteLinkForChat:self.chatId completion:^(NSString *link, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		strongSelf.primaryLink = error ? @"" : link;
		[strongSelf stepFinishedWithFailure:NO];
	}];
	[TGInviteLinkService inviteLinksForChat:self.chatId revoked:NO completion:^(NSArray *links, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		strongSelf.links = [strongSelf secondaryLinksFrom:links];
		[strongSelf stepFinishedWithFailure:error != nil];
	}];
	[TGInviteLinkService inviteLinksForChat:self.chatId revoked:YES completion:^(NSArray *links, TDError *error) {
		__strong typeof(weakSelf) strongSelf = weakSelf;
		strongSelf.revokedLinks = links ?: [NSArray array];
		[strongSelf stepFinishedWithFailure:error != nil];
	}];
	self.nextRequestOffset = nil;
	NSInteger requestReloadLimit = MAX((NSInteger)self.requests.count, kInviteRequestPageLimit);
	NSInteger generation = self.requestsGeneration;
	[TGInviteLinkService joinRequestsForChat:self.chatId inviteLink:nil query:nil offsetRequest:nil
									   limit:requestReloadLimit
								  completion:^(NSArray *requests, NSInteger total, TDChatJoinRequest *nextOffset, TDError *error) {
									  __strong typeof(weakSelf) strongSelf = weakSelf;
									  if (!strongSelf || strongSelf.requestsGeneration != generation)
										  return;
									  strongSelf.requests = requests ?: [NSArray array];
									  strongSelf.requestTotal = total;
									  strongSelf.nextRequestOffset = requests.count ? nextOffset : nil;
									  [strongSelf stepFinishedWithFailure:error != nil];
								  }];
}

- (BOOL)canLoadMoreRequests {
	return self.loaded && self.requests.count && self.requestTotal > (NSInteger)self.requests.count;
}

- (void)loadMoreRequests {
	if (self.loadingMoreRequests || self.outstanding > 0 || !self.nextRequestOffset)
		return;
	self.loadingMoreRequests = YES;
	self.requestsMoreFailed = NO;
	TDChatJoinRequest *offset = self.nextRequestOffset;
	NSInteger generation = self.requestsGeneration;

	__weak typeof(self) weakSelf = self;
	[TGInviteLinkService joinRequestsForChat:self.chatId inviteLink:nil query:nil offsetRequest:offset
									   limit:kInviteRequestPageLimit
								  completion:^(NSArray *requests, NSInteger total, TDChatJoinRequest *nextOffset, TDError *error) {
									  __strong typeof(weakSelf) strongSelf = weakSelf;
									  if (!strongSelf || strongSelf.requestsGeneration != generation)
										  return;
									  strongSelf.loadingMoreRequests = NO;
									  if (error) {
										  strongSelf.requestsMoreFailed = YES;
										  [strongSelf refreshModels];
										  return;
									  }
									  NSMutableArray *combined = [NSMutableArray arrayWithArray:strongSelf.requests ?: [NSArray array]];
									  [combined addObjectsFromArray:requests];
									  strongSelf.requests = combined;
									  strongSelf.requestTotal = total;
									  strongSelf.nextRequestOffset = requests.count ? nextOffset : nil;
									  [strongSelf refreshModels];
								  }];
}

@end
