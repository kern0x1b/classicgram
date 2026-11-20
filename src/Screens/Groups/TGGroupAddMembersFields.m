#import "TGGroupAddMembersFields.h"
#import "TDUser.h"
#import "TDUsernames.h"
#import "TGStrings.h"

NSString *TGGroupAddMembersName(TDUser *user) {
	NSString *first = user.firstName;
	NSString *last = user.lastName;
	NSString *name = last.length
		? (first.length ? [NSString stringWithFormat:@"%@ %@", first, last] : last)
		: first;
	if (!name.length)
		name = user.usernames.activeUsernames.firstObject;
	return name.length ? name : TGStr_Contacts_UnknownName();
}

NSString *TGGroupAddMembersSubtitle(TDUser *user) {
	NSString *username = user.usernames.activeUsernames.firstObject;
	return username.length ? [NSString stringWithFormat:@"@%@", username] : nil;
}
