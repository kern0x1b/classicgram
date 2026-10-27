#import "TGContactsViewControllerInternal.h"

@implementation TGContactsViewController (Refresh)

- (void)refreshTable {
	[self sortUsers];
	[self applyFilter];
	[self rebuildContactGroups];
	[self refreshScreen];
	[self updateEmptyState];
	[self updatePhonebookAccess];
}

- (void)reloadTableSoon {
	[NSObject cancelPreviousPerformRequestsWithTarget:self
											 selector:@selector(reloadTableNow)
											   object:nil];
	[self performSelector:@selector(reloadTableNow) withObject:nil afterDelay:0.15f];
}

- (void)reloadTableNow {
	[self refreshScreen];
	[self updateEmptyState];
}

- (void)userStatusChanged:(NSNotification *)note {
	int64_t userId = [note.userInfo[@"userId"] longLongValue];
	NSDictionary *status = note.userInfo[@"status"];
	if (![status isKindOfClass:NSDictionary.class])
		return;
	NSMutableArray *updated = [self.users mutableCopy];
	for (NSInteger i = 0; i < updated.count; i++) {
		NSDictionary *u = updated[i];
		if ([u[@"id"] longLongValue] != userId)
			continue;
		NSMutableDictionary *next = [u mutableCopy];
		next[@"isOnline"] = status[@"isOnline"] ?: @(NO);
		next[@"statusText"] = status[@"text"] ?: @"";
		next[@"statusRank"] = status[@"rank"] ?: @(0);
		updated[i] = next;
		break;
	}
	self.users = updated;
	[NSObject cancelPreviousPerformRequestsWithTarget:self
											 selector:@selector(applyPendingStatusChanges)
											   object:nil];
	[self performSelector:@selector(applyPendingStatusChanges) withObject:nil afterDelay:0];
}

- (void)applyPendingStatusChanges {
	[self refreshTable];
}

@end
