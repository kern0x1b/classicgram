#import "TGJoinedMemberPageMerge.h"
#import "TDLib.h"

NSArray<TDChatInviteLinkMember *> *TGJoinedMembersWithPageAppended(NSArray<TDChatInviteLinkMember *> *existing, NSArray<TDChatInviteLinkMember *> *page) {
	if (!page.count)
		return nil;
	NSArray *kept = existing;

	NSMutableSet *known = [NSMutableSet set];
	for (TDChatInviteLinkMember *member in kept)
		[known addObject:@(member.userId)];

	NSMutableArray *fresh = [NSMutableArray array];
	for (TDChatInviteLinkMember *member in page) {
		if ([known containsObject:@(member.userId)])
			continue;
		[known addObject:@(member.userId)];
		[fresh addObject:member];
	}
	if (!fresh.count)
		return nil;
	return kept ? [kept arrayByAddingObjectsFromArray:fresh] : fresh;
}
