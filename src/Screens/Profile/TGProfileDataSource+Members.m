#import "TGProfileDataSourceInternal.h"
#import "TGProfileViewController.h"
#import "TGProfileViewControllerInternal.h"
#import "TGUserDisplayNameStore.h"
#import "TGLocalization.h"
#import "TGProfileStyle.h"

static NSString *TGProfileMemberRoleLabel(NSString *status) {
	if ([status isEqualToString:@"creator"])
		return @"owner";
	if ([status isEqualToString:@"administrator"])
		return @"admin";
	return @"";
}

@implementation TGProfileDataSource (Members)

- (TGTableSection *)membersSection {
	TGTableSection *section = [TGTableSection sectionWithIdentifier:@"members" header:nil footer:nil];
	for (id member in self.controller.members) {
		if (![member isKindOfClass:[NSDictionary class]])
			continue;
		[section addRow:[self rowForMember:member]];
	}
	return section;
}

- (TGTableRow *)rowForMember:(NSDictionary *)member {
	int64_t userId = TGProfileInt64(member[@"id"]);
	NSString *name = TGProfileText(member[@"name"]) ?: TGProfileText([TGUserDisplayNameStore nameForUserId:userId]);
	NSString *role = TGProfileMemberRoleLabel(TGProfileText(member[@"status"]));
	dispatch_block_t action = nil;
	if (userId) {
		__weak TGProfileViewController *weakController = self.controller;
		action = ^{ [weakController openMember:member]; };
	}
	return [TGTableRow avatarRowWithIdentifier:[NSString stringWithFormat:@"member-%lld", userId]
										 title:name ?: @""
									  subtitle:role
										userId:userId
										action:action];
}

@end
