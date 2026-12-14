#import "TGContactsViewControllerInternal.h"
#import "TGContactsService.h"
#import "TDUser.h"
#import "TDUsernames.h"

static const NSTimeInterval kServerContactSearchDebounce = 0.35;

@implementation TGContactsViewController (Filtering)

- (BOOL)matchesQuery:(TDUser *)u query:(NSString *)query {
	if ([TGContactName(u) rangeOfString:query options:NSCaseInsensitiveSearch].length)
		return YES;
	if ([u.usernames.activeUsernames.firstObject rangeOfString:query options:NSCaseInsensitiveSearch].length)
		return YES;
	if ([u.phoneNumber rangeOfString:query options:NSCaseInsensitiveSearch].length)
		return YES;
	return NO;
}

- (void)applyFilter {
	NSString *query = [self.searchQuery
		stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (!query.length) {
		self.filteredUsers = nil;
		return;
	}
	NSMutableArray *out = [NSMutableArray array];
	NSMutableSet *seen = [NSMutableSet set];
	for (TDUser *u in self.users) {
		if (![self matchesQuery:u query:query])
			continue;
		[out addObject:u];
		[seen addObject:@(u.identifier)];
	}
	if ([self.serverQuery isEqualToString:query]) {
		for (TDUser *u in self.serverUsers) {
			NSNumber *key = @(u.identifier);
			if (key.longLongValue == 0 || [seen containsObject:key])
				continue;
			[seen addObject:key];
			[out addObject:u];
		}
	}
	self.filteredUsers = out;
}

- (void)applySearchText:(NSString *)text {
	self.searchQuery = text;
	if (!text.length) {
		self.serverUsers = nil;
		self.serverQuery = nil;
	}
	[self applyFilter];
	[self rebuildContactGroups];
	[self refreshScreen];
	[self updateEmptyState];
	[NSObject cancelPreviousPerformRequestsWithTarget:self
											 selector:@selector(runServerContactSearch)
											   object:nil];
	[self performSelector:@selector(runServerContactSearch) withObject:nil afterDelay:kServerContactSearchDebounce];
}

- (void)runServerContactSearch {
	NSString *query = [self.searchQuery
		stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (query.length < 2)
		return;
	__weak typeof(self) weakSelf = self;
	[TGContactsService searchContacts:query limit:30 completion:^(NSArray *users, TDError *error) {
		TGContactsViewController *strongSelf = weakSelf;
		if (!strongSelf)
			return;
		NSString *current = [strongSelf.searchQuery
			stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
		if (![current isEqualToString:query])
			return;
		if (error != nil)
			return;
		strongSelf.serverQuery = query;
		strongSelf.serverUsers = [users isKindOfClass:NSArray.class] ? users : @[];
		[strongSelf applyFilter];
		[strongSelf rebuildContactGroups];
		[strongSelf refreshScreen];
		[strongSelf updateEmptyState];
	}];
}

@end
