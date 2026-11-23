#import "TGPrivacyContactFields.h"
#import "TDUser.h"
#import "TDUsernames.h"
#import "TGStrings.h"

NSString *TGPrivacyContactName(TDUser *contact) {
	NSMutableString *name = [NSMutableString string];
	if (contact.firstName.length)
		[name appendString:contact.firstName];
	if (contact.lastName.length) {
		if (name.length)
			[name appendString:@" "];
		[name appendString:contact.lastName];
	}
	if (!name.length) {
		NSString *username = contact.usernames.activeUsernames.firstObject;
		if (username.length)
			return username;
		return TGStr_Contacts_UnknownName();
	}
	return name;
}

BOOL TGPrivacyContactChosen(TDUser *contact, NSArray *chosen) {
	return [chosen containsObject:@(contact.identifier)];
}
