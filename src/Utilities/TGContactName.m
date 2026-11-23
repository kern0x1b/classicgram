#import "TGContactName.h"
#import "TDFile.h"
#import "TDProfilePhoto.h"
#import "TDUser.h"
#import "TDUsernames.h"
#import "TGStrings.h"

const CGFloat kContactRowHeight = 51.0f;

NSString *TGContactString(NSDictionary *u, NSString *key) {
	id value = u[key];
	return [value isKindOfClass:NSString.class] ? value : @"";
}

NSString *TGContactName(TDUser *u) {
	NSString *name = [[NSString stringWithFormat:@"%@ %@", u.firstName, u.lastName]
		stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
	if (name.length)
		return name;
	NSString *username = u.usernames.activeUsernames.firstObject;
	if (username.length)
		return [NSString stringWithFormat:@"@%@", username];
	return u.phoneNumber.length ? u.phoneNumber : TGStr_Contacts_UnknownName();
}

NSNumber *TGContactPhotoFileId(TDUser *u) {
	TDFile *photo = u.profilePhoto.small;
	return photo ? @(photo.identifier) : nil;
}
