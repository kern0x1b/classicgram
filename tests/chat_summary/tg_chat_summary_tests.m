#import "tg_chat_summary_tests.h"
#import "TDFixtures.h"
#import "../../src/Wire/Flatten/TGChatSummary.h"
#import "TDChat.h"
#import "TDSupergroup.h"

static NSDictionary *TGChatSummaryTestFile(int32_t identifier) {
	return TDFixtureJSON(@"file", @{ @"id" : @(identifier)});
}

static NSDictionary *TGChatSummaryTestPhoto(int32_t identifier) {
	return TDFixtureJSON(@"chatPhotoInfo", @{ @"small" : TGChatSummaryTestFile(identifier), @"big" : TGChatSummaryTestFile(identifier)});
}

static NSDictionary *TGChatSummaryTestPrivateType(void) {
	return TDFixtureJSON(@"chatTypePrivate", @{ @"user_id" : @1});
}

static NSDictionary *TGChatSummaryTestBasicGroupType(void) {
	return TDFixtureJSON(@"chatTypeBasicGroup", @{ @"basic_group_id" : @3});
}

static NSDictionary *TGChatSummaryTestSupergroupType(BOOL isChannel) {
	return TDFixtureJSON(@"chatTypeSupergroup", @{ @"supergroup_id" : @7, @"is_channel" : @(isChannel)});
}

static TDChat *TGChatSummaryTestChat(int64_t chatId, NSString *title, NSDictionary *type, NSDictionary *photo) {
	NSMutableDictionary *json = [NSMutableDictionary dictionaryWithDictionary:TDFixtureJSON(@"chat", @{ @"id" : @(chatId),
		@"title" : title, @"type" : type})];
	if (photo)
		json[@"photo"] = photo;
	return [TDChat objectWithJSON:json];
}

static TDSupergroup *TGChatSummaryTestSupergroup(NSArray *activeUsernames, NSString *editableUsername, int32_t memberCount,
		BOOL isVerified, BOOL isScam, BOOL isFake) {
	return [TDSupergroup objectWithJSON:TDFixtureJSON(@"supergroup", @{ @"id" : @7,
		@"usernames" : TDFixtureJSON(@"usernames", @{ @"active_usernames" : activeUsernames, @"editable_username" : editableUsername}),
		@"member_count" : @(memberCount),
		@"verification_status" : TDFixtureJSON(@"verificationStatus", @{ @"is_verified" : @(isVerified),
			@"is_scam" : @(isScam), @"is_fake" : @(isFake)})})];
}

TGTestOutcome TGChatSummaryTestChannelDerivesKindUsernameAndCounts(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChat *chat = TGChatSummaryTestChat(-1007, @"Alpha Channel", TGChatSummaryTestSupergroupType(YES), TGChatSummaryTestPhoto(7));
	TDSupergroup *supergroup = TGChatSummaryTestSupergroup(@[@"alpha", @"beta"], @"", 42, YES, NO, YES);
	TGChatSummary *summary = [TGChatSummary summaryForChat:chat supergroup:supergroup savedChatId:0 savedTitle:@"Saved"];

	TGTestExpectEqualLongLong(&outcome, summary.chatId, -1007, "the summary must carry the chat id");
	TGTestExpectTrue(&outcome, [summary.title isEqualToString:@"Alpha Channel"], "the title must come from the chat");
	TGTestExpectTrue(&outcome, summary.isChannel && !summary.isGroup && !summary.isPrivate,
			"a channel supergroup must be a channel, not a group or a private chat");
	TGTestExpectTrue(&outcome, [summary.username isEqualToString:@"alpha"],
			"the first active username must be the username");
	TGTestExpectEqualInteger(&outcome, summary.memberCount.integerValue, 42,
			"the member count must come from the supergroup");
	TGTestExpectTrue(&outcome, summary.isVerified && !summary.isScam && summary.isFake,
			"the verification flags must come from the supergroup");
	TGTestExpectEqualLongLong(&outcome, summary.photoFileId.longLongValue, 7,
			"the small photo file must be the photo");
	TGTestExpectTrue(&outcome, !summary.isSaved, "an ordinary chat must not be the saved messages chat");

	return outcome;
}

TGTestOutcome TGChatSummaryTestGroupUsesEditableUsernameWhenNoActiveOne(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChat *chat = TGChatSummaryTestChat(-2002, @"Gamma Group", TGChatSummaryTestSupergroupType(NO), nil);
	TDSupergroup *supergroup = TGChatSummaryTestSupergroup(@[], @"gamma", 3, NO, NO, NO);
	TGChatSummary *summary = [TGChatSummary summaryForChat:chat supergroup:supergroup savedChatId:0 savedTitle:@"Saved"];

	TGTestExpectTrue(&outcome, summary.isGroup && !summary.isChannel,
			"a supergroup that is not a channel must be a group");
	TGTestExpectTrue(&outcome, [summary.username isEqualToString:@"gamma"],
			"the editable username must be used when no username is active");
	TGTestExpectEqualInteger(&outcome, summary.memberCount.integerValue, 3,
			"the member count must come from the supergroup");
	TGTestExpectTrue(&outcome, !summary.isVerified, "an unverified supergroup must not be verified");
	TGTestExpectTrue(&outcome, summary.photoFileId == nil, "a chat without a photo must have no photo file");

	return outcome;
}

TGTestOutcome TGChatSummaryTestBasicGroupNeedsNoSupergroupDetails(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChat *chat = TGChatSummaryTestChat(-3003, @"Basic", TGChatSummaryTestBasicGroupType(), TGChatSummaryTestPhoto(9));
	TGChatSummary *summary = [TGChatSummary summaryForChat:chat supergroup:nil savedChatId:0 savedTitle:@"Saved"];

	TGTestExpectTrue(&outcome, summary.isGroup && !summary.isChannel && !summary.isPrivate,
			"a basic group must be a group and nothing else");
	TGTestExpectTrue(&outcome, summary.username == nil, "a basic group must have no username");
	TGTestExpectTrue(&outcome, summary.memberCount == nil, "a basic group must have no member count in the summary");
	TGTestExpectEqualLongLong(&outcome, summary.photoFileId.longLongValue, 9,
			"the basic group photo must still be read");

	return outcome;
}

TGTestOutcome TGChatSummaryTestPrivateChatIsPrivateAndNotAGroup(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChat *chat = TGChatSummaryTestChat(1, @"Alice", TGChatSummaryTestPrivateType(), nil);
	TGChatSummary *summary = [TGChatSummary summaryForChat:chat supergroup:nil savedChatId:0 savedTitle:@"Saved"];

	TGTestExpectTrue(&outcome, summary.isPrivate, "a private chat must be private");
	TGTestExpectTrue(&outcome, !summary.isGroup && !summary.isChannel,
			"a private chat must be neither a group nor a channel");
	TGTestExpectTrue(&outcome, summary.username == nil, "a private chat without details must have no username");

	return outcome;
}

TGTestOutcome TGChatSummaryTestSupergroupWithoutDetailsLeavesCountsNil(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChat *chat = TGChatSummaryTestChat(-4004, @"Loading", TGChatSummaryTestSupergroupType(YES), nil);
	TGChatSummary *summary = [TGChatSummary summaryForChat:chat supergroup:nil savedChatId:0 savedTitle:@"Saved"];

	TGTestExpectTrue(&outcome, summary.isChannel && !summary.isGroup,
			"the chat type alone must say a supergroup chat is a channel");
	TGTestExpectTrue(&outcome, summary.memberCount == nil, "without supergroup details the member count must be unknown");
	TGTestExpectTrue(&outcome, summary.username == nil, "without supergroup details the username must be unknown");
	TGTestExpectTrue(&outcome, !summary.isVerified && !summary.isScam && !summary.isFake,
			"without supergroup details no verification flag may be set");

	return outcome;
}

TGTestOutcome TGChatSummaryTestSavedChatUsesSavedTitleAndDropsPhoto(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChat *chat = TGChatSummaryTestChat(555, @"Me", TGChatSummaryTestPrivateType(), TGChatSummaryTestPhoto(7));
	TGChatSummary *summary = [TGChatSummary summaryForChat:chat supergroup:nil savedChatId:555 savedTitle:@"Saved Messages"];

	TGTestExpectTrue(&outcome, summary.isSaved, "the chat with the saved chat id must be the saved messages chat");
	TGTestExpectTrue(&outcome, [summary.title isEqualToString:@"Saved Messages"],
			"the saved messages chat must use the saved title");
	TGTestExpectTrue(&outcome, summary.photoFileId == nil, "the saved messages chat must have no photo");

	return outcome;
}

TGTestOutcome TGChatSummaryTestZeroSavedChatIdMarksNothingSaved(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChat *chat = TGChatSummaryTestChat(555, @"Alice", TGChatSummaryTestPrivateType(), TGChatSummaryTestPhoto(7));
	TGChatSummary *summary = [TGChatSummary summaryForChat:chat supergroup:nil savedChatId:0 savedTitle:@"Saved Messages"];

	TGTestExpectTrue(&outcome, !summary.isSaved, "a zero saved chat id must not mark any chat as saved");
	TGTestExpectTrue(&outcome, [summary.title isEqualToString:@"Alice"], "an ordinary chat must keep its own title");
	TGTestExpectEqualLongLong(&outcome, summary.photoFileId.longLongValue, 7, "an ordinary chat must keep its photo");

	return outcome;
}
