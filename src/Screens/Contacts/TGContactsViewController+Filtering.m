#import "TGContactsViewControllerInternal.h"
#import "TGContactsService.h"

@implementation TGContactsViewController (Filtering)

- (BOOL)matchesQuery:(NSDictionary *)u query:(NSString *)query {
	if ([TGContactName(u) rangeOfString:query options:NSCaseInsensitiveSearch].length)
		return YES;
	if ([TGContactString(u, @"username") rangeOfString:query
											   options:NSCaseInsensitiveSearch]
			.length)
		return YES;
	if ([TGContactString(u, @"phone") rangeOfString:query
											options:NSCaseInsensitiveSearch]
			.length)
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
	for (NSDictionary *u in self.users) {
		if (![self matchesQuery:u query:query])
			continue;
		[out addObject:u];
		[seen addObject:@([u[@"id"] longLongValue])];
	}
	if ([self.serverQuery isEqualToString:query]) {
		for (NSDictionary *u in self.serverUsers) {
			if (![u isKindOfClass:NSDictionary.class])
				continue;
			NSNumber *key = @([u[@"id"] longLongValue]);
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
	[self performSelector:@selector(runServerContactSearch) withObject:nil afterDelay:0.35f];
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
