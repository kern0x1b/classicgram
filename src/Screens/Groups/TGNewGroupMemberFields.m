#import "TGNewGroupMemberFields.h"
#import "TDUser.h"
#import "TGContactName.h"

NSString *TGNewGroupMemberName(TDUser *contact) {
	return TGContactName(contact);
}

BOOL TGNewGroupMemberChosen(TDUser *contact, NSArray *selected) {
	return [selected containsObject:@(contact.identifier)];
}
