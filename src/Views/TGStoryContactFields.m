#import "TGStoryContactFields.h"
#import "TDUser.h"
#import "TDUsernames.h"
#import "TGStrings.h"

NSString *TGStoryContactName(TDUser *contact) {
	NSString *first = contact.firstName;
	NSString *last = contact.lastName;
	if (first.length > 0 && last.length > 0)
		return [NSString stringWithFormat:@"%@ %@", first, last];
	if (first.length > 0)
		return first;
	if (last.length > 0)
		return last;
	NSString *username = contact.usernames.activeUsernames.firstObject;
	return username.length > 0 ? username : TGStr_Attachment_Contact();
}
