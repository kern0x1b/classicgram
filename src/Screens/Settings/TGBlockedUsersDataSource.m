#import "TGBlockedUsersDataSource.h"
#import "TGTableRow.h"
#import "TGStrings.h"
#import "TGListLoadFailure.h"

@implementation TGBlockedUsersDataSource

- (BOOL)isLoading {
	return !self.loaded && !TGListShowsLoadFailureNotice(self.loadFailed, self.senders.count);
}

- (BOOL)loadFailedNotice {
	return TGListShowsLoadFailureNotice(self.loadFailed, self.senders.count);
}

- (void)addSender {
	if (self.onAdd)
		self.onAdd();
}

- (void)loadMoreSenders {
	if (self.onLoadMore)
		self.onLoadMore();
}

- (NSArray *)senderRows {
	NSMutableArray *rows = [NSMutableArray array];
	for (NSDictionary *sender in self.senders) {
		id name = sender[@"name"];
		NSString *title = [name isKindOfClass:[NSString class]] ? name : TGStr_User_DeletedAccount();
		NSString *username = [sender[@"username"] isKindOfClass:[NSString class]] ? sender[@"username"] : @"";
		NSString *detail = [sender[@"isChat"] boolValue]
			? TGStr_Conversation_InfoGroup()
			: (username.length ? [@"@" stringByAppendingString:username] : @"");
		NSString *identifier = [NSString stringWithFormat:@"blocked.%lld", [sender[@"id"] longLongValue]];
		[rows addObject:[[TGTableRow subtitleRowWithIdentifier:identifier
			title:title
			subtitle:detail
			action:nil] styledWithTitleStyle:TGTableTextStyleBold17
			detailStyle:TGTableTextStyleSystem
			detailLines:1
			disclosed:NO]];
	}
	return rows;
}

- (void)unblockSenderAt:(NSInteger)value {
	if (value < 0 || (NSUInteger)value >= self.senders.count)
		return;
	NSDictionary *sender = self.senders[(NSUInteger)value];
	if (![sender[@"id"] isKindOfClass:[NSNumber class]])
		return;
	[self.senders removeObjectAtIndex:(NSUInteger)value];
	if (self.onUnblock)
		self.onUnblock(sender);
}

@end
