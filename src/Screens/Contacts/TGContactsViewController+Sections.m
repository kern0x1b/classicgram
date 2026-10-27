#import "TGContactsViewControllerInternal.h"
#import "TGContactBannerData.h"
#import "TGContactDividerData.h"
#import "TGTableRow.h"
#import "TGTableSection.h"
#import "TGStrings.h"

static const NSInteger kContactBannerRowHeight = 40;
static const NSUInteger kContactIndexTitleMinimum = 10;

@implementation TGContactsViewController (Sections)

- (NSArray *)sectionsForScreen {
	NSMutableArray *sections = [NSMutableArray array];
	if ([self phonebookBannerVisible]) {
		TGTableSection *banner = [TGTableSection sectionWithIdentifier:@"phonebook" header:nil footer:nil];
		[banner addRow:[self phonebookBannerRow]];
		[sections addObject:banner];
	}
	if (self.filteredUsers) {
		TGTableSection *matches = [TGTableSection sectionWithIdentifier:@"matches" header:nil footer:nil];
		[matches addRows:[self contactRowsForUsers:self.filteredUsers]];
		[sections addObject:matches];
		return sections;
	}
	NSArray *actions = [self actionRowIdentifiers];
	if (actions.count) {
		TGTableSection *actionSection = [TGTableSection sectionWithIdentifier:@"actions" header:nil footer:nil];
		for (NSString *action in actions)
			[actionSection addRow:[self actionRowForIdentifier:action]];
		[sections addObject:actionSection];
	}
	for (NSUInteger index = 0; index < self.contactGroups.count; index++) {
		NSString *title = self.contactGroupTitles[index];
		TGTableSection *section = [TGTableSection sectionWithIdentifier:[@"letter_" stringByAppendingString:title]
																 header:nil
																 footer:nil];
		section.headerSlotData = [TGContactDividerData dataWithTitle:title first:(sections.count == 0)];
		section.headerSlotHeight = kContactSectionHeight;
		[section addRows:[self contactRowsForUsers:self.contactGroups[index]]];
		[sections addObject:section];
	}
	return sections;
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
		for (NSDictionary *u in self.users) {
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

- (NSArray *)actionRowIdentifiers {
	if (self.pickerMode)
		return nil;
	NSMutableArray *rows = [NSMutableArray arrayWithObjects:
			TGContactActionInvite, TGContactActionNewGroup, TGContactActionNewChannel, nil];
	if ([self shareableLink].length)
		[rows addObject:TGContactActionLink];
	return rows;
}

- (TGTableRow *)phonebookBannerRow {
	TGContactBannerData *data = [TGContactBannerData dataWithTitle:TGStr_Contacts_AccessDeniedError()];
	TGTableRow *row = [TGTableRow componentRowWithIdentifier:@"phonebook.denied" height:kContactBannerRowHeight data:data];
	__weak typeof(self) weakSelf = self;
	row.action = ^{
		[weakSelf phonebookDeniedBannerPressed];
	};
	return row;
}

@end
