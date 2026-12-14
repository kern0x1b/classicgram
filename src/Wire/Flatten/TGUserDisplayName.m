#import "TGUserDisplayName.h"

#import "TDLib.h"
#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGFlattenValues.h"

NSString *TGUserDisplayName(TDUser *user) {
	if (!user)
		return @"";
	NSString *joined = [NSString stringWithFormat:@"%@ %@", user.firstName ?: @"", user.lastName ?: @""];
	NSString *name = [joined stringByTrimmingCharactersInSet:
		[NSCharacterSet whitespaceCharacterSet]];
	if (TGFlattenLength(name))
		return name;
	NSString *username = user.usernames.activeUsernames.firstObject;
	if (TGFlattenLength(username))
		return username;
	return TGStr_User_DeletedAccount();
}
