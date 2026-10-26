#import "TGLinkJoinsDataSource.h"
#import "TGTableRow.h"
#import "TGStrings.h"
#import "TGDateUtils.h"

static NSString *TGLinkJoinDateText(id value) {
	if (![value isKindOfClass:[NSNumber class]])
		return @"";
	NSTimeInterval seconds = [value doubleValue];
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
	for (id raw in self.members) {
		NSDictionary *member = [raw isKindOfClass:[NSDictionary class]] ? raw : @{};
		NSString *name = [member[@"name"] isKindOfClass:[NSString class]] ? member[@"name"] : @"";
		int64_t userId = [member[@"userId"] longLongValue];
		NSString *identifier = [NSString stringWithFormat:@"join.%lld", userId];
		NSString *when = TGLinkJoinDateText(member[@"date"]);
		[rows addObject:[TGTableRow avatarRowWithIdentifier:identifier
			title:name
			subtitle:when
			userId:userId
			action:^{
				TGLinkJoinsDataSource *strongSelf = weakSelf;
				if (strongSelf.onOpen)
					strongSelf.onOpen(member);
			}]];
	}
	return rows;
}

@end
