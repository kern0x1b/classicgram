#import "TGUserDisplayName.h"

#import "TGLocalization.h"
#import "TGStrings.h"
#import "TGFlattenValues.h"

static NSString *TGUserDisplayNameString(id value) {
	return [value isKindOfClass:NSString.class] ? value : @"";
}

static NSString *TGUserDisplayNameUsername(NSDictionary *user) {
	NSArray *active = TGFlattenDictOf(TGFlattenDictOf(user)[@"usernames"])[@"active_usernames"];
	if (![active isKindOfClass:NSArray.class] || ![TGFlattenCollectionOf(active) count])
		return @"";
	return TGUserDisplayNameString([active objectAtIndex:0]);
}

NSString *TGUserDisplayName(NSDictionary *user) {
	if (![user isKindOfClass:NSDictionary.class])
		return @"";
	NSString *joined = [NSString stringWithFormat:@"%@ %@",
		TGUserDisplayNameString(TGFlattenDictOf(user)[@"first_name"]),
		TGUserDisplayNameString(TGFlattenDictOf(user)[@"last_name"])];
	NSString *name = [joined stringByTrimmingCharactersInSet:
		[NSCharacterSet whitespaceCharacterSet]];
	if (TGFlattenLength(name))
		return name;
	NSString *username = TGUserDisplayNameUsername(user);
	if (TGFlattenLength(username))
		return username;
	return TGStr_User_DeletedAccount();
}
