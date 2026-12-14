#import "TDUser.h"
#import "TGContactsViewControllerInternal.h"
#import "TGNotificationCatalog.h"
#import "TGClient+UserStatus.h"
#import "TGContactsService.h"

static const NSTimeInterval kContactsReloadCoalesceDelay = 0.15;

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
	[self performSelector:@selector(reloadTableNow) withObject:nil afterDelay:kContactsReloadCoalesceDelay];
}

- (void)reloadTableNow {
	[self refreshScreen];
	[self updateEmptyState];
}

- (void)userStatusChanged:(TGUserStatusDidChangePayload *)payload {
	int64_t userId = payload.userId;
	TDUser *record = [TGContactsService cachedUserForUserId:userId];
	if (!record)
		return;
	NSMutableArray *updated = [self.users mutableCopy];
	for (NSInteger i = 0; i < updated.count; i++) {
		TDUser *u = updated[i];
		if (u.identifier != userId)
			continue;
		updated[i] = record;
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
