#import "TGInviteFriendFields.h"
#import "TGContactName.h"

NSString *TGInviteFriendPhone(NSDictionary *entry) {
	return TGContactString(entry, @"phone");
}

NSString *TGInviteFriendName(NSDictionary *entry) {
	NSString *first = TGContactString(entry, @"first_name");
	NSString *last = TGContactString(entry, @"last_name");
	NSString *name = [[NSString stringWithFormat:@"%@ %@", first, last]
		stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
	return name.length ? name : [NSString stringWithFormat:@"+%@", TGInviteFriendPhone(entry)];
}

NSString *TGInviteFriendDetail(NSDictionary *entry) {
	NSString *phone = TGInviteFriendPhone(entry);
	return phone.length ? [NSString stringWithFormat:@"+%@", phone] : @"";
}

BOOL TGInviteFriendHasPhone(NSDictionary *entry) {
	return TGInviteFriendPhone(entry).length > 0;
}

BOOL TGInviteFriendNoPhone(NSDictionary *entry) {
	return !TGInviteFriendHasPhone(entry);
}
