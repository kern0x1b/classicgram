#import "TDUser.h"
#import "TGContactsViewControllerInternal.h"
#import "TGContactRowData.h"
#import "TGStrings.h"

static const NSUInteger kContactIndexTitleMinimum = 10;

@implementation TGContactsViewController (Sections)

- (NSArray *)contactModels {
	NSMutableArray *models = [NSMutableArray array];
	if (self.filteredUsers) {
		for (TDUser *user in self.filteredUsers)
			[models addObject:[self contactModelForUser:user title:@"" groupIndex:0]];
		return models;
	}
	for (NSUInteger index = 0; index < self.contactGroups.count; index++) {
		NSString *title = self.contactGroupTitles[index];
		for (TDUser *user in self.contactGroups[index])
			[models addObject:[self contactModelForUser:user title:title groupIndex:(NSInteger)index]];
	}
	return models;
}

- (TGContactRowData *)contactModelForUser:(TDUser *)user title:(NSString *)title groupIndex:(NSInteger)groupIndex {
	TGContactRowData *model = [self contactRowDataForUser:user];
	model.sectionTitle = title;
	model.groupIndex = groupIndex;
	model.removable = !self.pickerMode;
	return model;
}

- (NSArray *)indexTitlesForScreen {
	if (!self.contactGroupTitles.count || self.filteredUsers || (self.sortByLastSeen && !self.pickerMode))
		return nil;
	NSMutableArray *indices = [NSMutableArray arrayWithObject:UITableViewIndexSearch];
	[indices addObjectsFromArray:self.contactGroupTitles];
	return indices.count > kContactIndexTitleMinimum ? indices : nil;
}

- (void)rebuildContactGroups {
	if (self.filteredUsers) {
		self.contactGroupTitles = nil;
		self.contactGroups = nil;
		return;
	}
	NSMutableArray *titles = [NSMutableArray array];
	NSMutableArray *groups = [NSMutableArray array];
	if (self.sortByLastSeen && !self.pickerMode) {
		if (self.users.count) {
			[titles addObject:TGContactsSortedByPresenceTitle()];
			[groups addObject:self.users];
		}
	} else {
		NSMutableDictionary *indexForLetter = [NSMutableDictionary dictionary];
		for (TDUser *u in self.users) {
			NSString *letter = TGContactSectionLetter(u, self.sortByFirstName);
			NSNumber *existing = indexForLetter[letter];
			if (!existing) {
				existing = @(titles.count);
				indexForLetter[letter] = existing;
				[titles addObject:letter];
				[groups addObject:[NSMutableArray array]];
			}
			[groups[existing.unsignedIntegerValue] addObject:u];
		}
	}
	self.contactGroupTitles = titles;
	self.contactGroups = groups;
}

@end
