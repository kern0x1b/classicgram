#import "TGCloseFriendsRows.h"
#import "TGCloseFriendsRow.h"
#import "TGStrings.h"
#import "TDLib.h"

static NSString *TGCloseFriendName(TDUser *user) {
	NSString *first = user.firstName ?: @"";
	NSString *last = user.lastName ?: @"";
	NSString *name = [[NSString stringWithFormat:@"%@ %@", first, last]
		stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
	return name.length ? name : TGStr_User_DeletedAccount();
}

NSArray *TGCloseFriendRows(NSArray *contacts, NSArray *closeUsers) {
	NSMutableSet *chosen = [NSMutableSet set];
	for (TDUser *user in closeUsers)
		[chosen addObject:@(user.identifier)];
	NSMutableArray *rows = [NSMutableArray arrayWithCapacity:contacts.count];
	for (TDUser *user in contacts) {
		TGCloseFriendsRow *row = [[TGCloseFriendsRow alloc] init];
		row.title = TGCloseFriendName(user);
		row.userId = user.identifier;
		row.selected = [chosen containsObject:@(user.identifier)];
		[rows addObject:row];
	}
	return rows;
}

NSArray *TGCloseFriendUserIds(NSArray *rows, NSArray *closeIds) {
	NSMutableOrderedSet *ids = [NSMutableOrderedSet orderedSet];
	NSMutableSet *rowIds = [NSMutableSet set];
	for (TGCloseFriendsRow *row in rows) {
		[rowIds addObject:@(row.userId)];
		if (row.selected)
			[ids addObject:@(row.userId)];
	}
	for (NSNumber *identifier in closeIds) {
		if (![rowIds containsObject:identifier])
			[ids addObject:identifier];
	}
	return ids.array;
}
