#import "tg_joined_member_page_merge_tests.h"
#import "TDChatInviteLinkMember.h"
#import "../../src/Screens/Profile/TGJoinedMemberPageMerge.h"

static TDChatInviteLinkMember *TGJoinedMergeTestMember(int64_t userId, int32_t joinedChatDate) {
	return [[TDChatInviteLinkMember alloc] initWithUserId:userId joinedChatDate:joinedChatDate
								  viaChatFolderInviteLink:NO
										   approverUserId:0];
}

TGTestOutcome TGJoinedMemberPageMergeTestAppendsAndDeduplicates(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *first = @[ TGJoinedMergeTestMember(11, 100), TGJoinedMergeTestMember(12, 90) ];
	NSArray *second = @[ TGJoinedMergeTestMember(13, 80) ];
	NSArray *merged = TGJoinedMembersWithPageAppended(first, second);

	TGTestExpectTrue(&outcome, merged.count == 3,
			"the next page of joins is appended to the ones already shown");
	TGTestExpectTrue(&outcome, [merged[2] userId] == 13,
		"the newly joined member lands at the end, in server order");
	TGTestExpectTrue(&outcome,
		TGJoinedMembersWithPageAppended(first, @[ TGJoinedMergeTestMember(12, 90) ]) == nil,
		"a page that only repeats the cursor member ends the paging");
	TGTestExpectTrue(&outcome, TGJoinedMembersWithPageAppended(first, @[]) == nil,
			"so does an empty page");
	TGTestExpectTrue(&outcome,
			TGJoinedMembersWithPageAppended(nil, second).count == 1,
			"the first page is accepted into an empty list");

	return outcome;
}
