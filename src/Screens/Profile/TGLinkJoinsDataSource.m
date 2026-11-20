#import "TGLinkJoinsDataSource.h"
#import "TGTableRow.h"
#import "TGStrings.h"
#import "TGDateUtils.h"
#import "TDLib.h"
#import "TGClient+ChatState.h"
#import "TGContactsService.h"

static NSString *TGLinkJoinDateText(int32_t seconds) {
	if (seconds <= 0)
		return @"";
	return [TGDateUtils stringForFullDateAndTime:(int)seconds];
}

@implementation TGLinkJoinsDataSource

- (NSString *)headerText {
	if (!self.loaded)
		return nil;
	if (!self.members.count)
		return TGStr_InviteLink_PeopleJoinedShortNone();
	if (self.total > (NSInteger)self.members.count)
		return TGStr_InviteLink_JoinedShowingLatestFormat((long)self.total, (long)self.members.count);
	return TGStr_InviteLink_PeopleJoinedShort(self.total);
}

- (BOOL)canLoadMore {
	return !self.exhausted;
}

- (void)loadMoreJoins {
	if (self.onLoadMore)
		self.onLoadMore();
}

- (NSArray *)joinRows {
	NSMutableArray *rows = [NSMutableArray array];
	__weak typeof(self) weakSelf = self;
	for (TDChatInviteLinkMember *member in self.members) {
		NSString *name = [TGContactsService nameForUserId:member.userId];
		NSString *identifier = [NSString stringWithFormat:@"join.%lld", member.userId];
		NSString *when = TGLinkJoinDateText(member.joinedChatDate);
		[rows addObject:[TGTableRow avatarRowWithIdentifier:identifier
													  title:name
												   subtitle:when
													 userId:member.userId
													 action:^{
														 TGLinkJoinsDataSource *strongSelf = weakSelf;
														 if (strongSelf.onOpen)
															 strongSelf.onOpen(member);
													 }]];
	}
	return rows;
}

@end
