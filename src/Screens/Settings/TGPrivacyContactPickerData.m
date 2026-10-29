#import "TDUser.h"
#import "TDUsernames.h"
#import "TGPrivacyContactPickerData.h"
#import "TGLocalization.h"
#import "TGStrings.h"

@implementation TGPrivacyContactPickerData

+ (instancetype)dataWithTitle:(NSString *)title chosen:(BOOL)chosen {
	TGPrivacyContactPickerData *data = [[self alloc] init];
	data->_title = [title copy];
	data->_chosen = chosen;
	return data;
}

+ (instancetype)dataFromUser:(TDUser *)user chosen:(NSArray *)chosen {
	BOOL isChosen = [chosen containsObject:@(user.identifier)];
	return [self dataWithTitle:[self nameOfUser:user] chosen:isChosen];
}

+ (NSString *)nameOfUser:(TDUser *)user {
	NSMutableString *name = [NSMutableString string];
	if (user.firstName.length)
		[name appendString:user.firstName];
	if (user.lastName.length) {
		if (name.length)
			[name appendString:@" "];
		[name appendString:user.lastName];
	}
	if (!name.length) {
		NSString *username = user.usernames.activeUsernames.firstObject;
		if (username.length)
			return username;
		return TGStr_Contacts_UnknownName();
	}
	return name;
}

@end
