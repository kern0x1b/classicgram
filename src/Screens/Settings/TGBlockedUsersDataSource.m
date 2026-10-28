#import "TGBlockedUsersDataSource.h"
#import "TGBlockedSender.h"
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
	for (TGBlockedSender *sender in self.senders) {
		NSString *title = sender.name;
		if (!title)
			title = TGStr_User_DeletedAccount();
		NSString *detail = @"";
		if (sender.isChat)
			detail = TGStr_Conversation_InfoGroup();
		else if (sender.username.length)
			detail = [@"@" stringByAppendingString:sender.username];
		NSString *identifier = [NSString stringWithFormat:@"blocked.%lld", sender.senderId];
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
	TGBlockedSender *sender = self.senders[(NSUInteger)value];
	[self.senders removeObjectAtIndex:(NSUInteger)value];
	if (self.onUnblock)
		self.onUnblock(sender);
}

@end
