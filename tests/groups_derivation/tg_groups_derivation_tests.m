#import "tg_groups_derivation_tests.h"
#import "TDFixtures.h"
#import <Foundation/Foundation.h>
#import "TGGroupsDerivation.h"
#import "TDChat.h"
#import "TDChatPermissions.h"
#import "TDChatMemberStatus.h"
#import "TDChatMemberStatusRestricted.h"
#import "TDChatAdministratorRights.h"
#import "TDChatInviteLink.h"
#import "TDBasicGroup.h"
#import "TDBasicGroupFullInfo.h"
#import "TDSupergroup.h"
#import "TDSupergroupFullInfo.h"
#import "TDCanTransferOwnershipResult.h"
#import "TDCanTransferOwnershipResultPasswordTooFresh.h"
#import "TDReportChatResult.h"
#import "TDReportChatResultOptionRequired.h"
#import "TDReportChatResultTextRequired.h"
#import "TDReportOption.h"
#import "TDProfileTab.h"

static NSMutableDictionary *TGGroupsDerivationPermissionJSON(BOOL value) {
	NSMutableDictionary *json = [NSMutableDictionary dictionaryWithObject:@"chatPermissions" forKey:@"@type"];
	for (NSString *key in [TDChatPermissions flagNames])
		json[key] = @(value);
	return json;
}

static NSDictionary *TGGroupsDerivationChatJSON(NSString *title, NSDictionary *permissions) {
	return TDFixtureJSON(@"chat", @{
		@"id" : @(-100123),
		@"title" : title,
		@"permissions" : permissions,
		@"video_chat" : TDFixtureJSON(@"videoChat", @{ @"group_call_id" : @77, @"has_participants" : @YES}),
	});
}

static NSDictionary *TGGroupsDerivationBasicGroupJSON(void) {
	return TDFixtureJSON(@"basicGroup", @{
		@"id" : @55,
		@"member_count" : @12,
		@"status" : TDFixtureJSON(@"chatMemberStatusCreator", @{ @"is_member" : @YES}),
		@"is_active" : @YES,
	});
}

static NSDictionary *TGGroupsDerivationBasicFullJSON(void) {
	return TDFixtureJSON(@"basicGroupFullInfo", @{
		@"description" : @"basic description",
		@"members" : @[],
		@"invite_link" : TDFixtureJSON(@"chatInviteLink", @{ @"invite_link" : @"https://t.me/+basic"}),
		@"can_hide_members" : @YES,
		@"can_toggle_aggressive_anti_spam" : @NO,
	});
}

static NSDictionary *TGGroupsDerivationSupergroupJSON(void) {
	return TDFixtureJSON(@"supergroup", @{
		@"id" : @66,
		@"usernames" : TDFixtureJSON(@"usernames", @{
			@"active_usernames" : @[ @"alpha", @"beta" ],
			@"disabled_usernames" : @[ @"old" ],
			@"editable_username" : @"alpha",
		}),
		@"status" : TDFixtureJSON(@"chatMemberStatusMember", @{}),
		@"member_count" : @41,
		@"is_channel" : @NO,
		@"is_forum" : @YES,
		@"is_broadcast_group" : @NO,
		@"paid_message_star_count" : @5,
		@"has_direct_messages_group" : @NO,
		@"restriction_info" : TDFixtureJSON(@"restrictionInfo", @{ @"restriction_reason" : @"reason text"}),
	});
}

static NSDictionary *TGGroupsDerivationSupergroupFullJSON(void) {
	return TDFixtureJSON(@"supergroupFullInfo", @{
		@"description" : @"group description",
		@"member_count" : @41,
		@"administrator_count" : @3,
		@"restricted_count" : @2,
		@"banned_count" : @1,
		@"slow_mode_delay" : @10,
		@"linked_chat_id" : @0,
		@"can_hide_members" : @YES,
		@"is_all_history_available" : @YES,
		@"has_hidden_members" : @NO,
		@"invite_link" : TDFixtureJSON(@"chatInviteLink", @{
			@"invite_link" : @"https://t.me/+sg",
			@"pending_join_request_count" : @3,
		}),
		@"unrestrict_boost_count" : @4,
		@"upgraded_from_basic_group_id" : @9,
		@"main_profile_tab" : TDFixtureJSON(@"profileTabGifts", @{}),
	});
}

TGTestOutcome TGGroupsDerivationTestDecodesChatPermissionsFromWire(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSMutableDictionary *json = TGGroupsDerivationPermissionJSON(YES);
	json[@"can_send_polls"] = @NO;
	TDChatPermissions *permissions = [TDChatPermissions objectWithJSON:json];

	TGTestExpectTrue(&outcome, permissions != nil, "a chatPermissions object must decode");
	TGTestExpectTrue(&outcome, !permissions.canSendPolls, "a false boolean field must decode as NO");
	TGTestExpectTrue(&outcome, permissions.canSendBasicMessages, "a true boolean field must decode as YES");
	TGTestExpectTrue(&outcome, [permissions.rawJSON isEqualToDictionary:json],
			"the decoded permissions must keep the JSON they came from");

	return outcome;
}

TGTestOutcome TGGroupsDerivationTestDecodesMemberStatusWithRestrictions(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *json = TDFixtureJSON(@"chatMemberStatusRestricted", @{
		@"is_member" : @YES,
		@"restricted_until_date" : @1700000000,
		@"permissions" : TGGroupsDerivationPermissionJSON(NO),
	});
	TDChatMemberStatus *status = [TDChatMemberStatus objectWithJSON:json];

	TGTestExpectEqualInteger(&outcome, status.kind, TDChatMemberStatusKindChatMemberStatusRestricted,
			"a restricted status must decode to its kind");
	TDChatMemberStatusRestricted *restricted = (TDChatMemberStatusRestricted *)status;
	TGTestExpectTrue(&outcome, restricted.isMember, "the isMember flag must be read as a BOOL");
	TGTestExpectEqualInteger(&outcome, restricted.restrictedUntilDate, 1700000000,
			"the restriction end date must be read as an int32");
	TGTestExpectTrue(&outcome, restricted.permissions != nil && !restricted.permissions.canSendPolls,
			"the nested permissions must decode");
	TGTestExpectTrue(&outcome, TGGroupsChatPermissionsRestricted(restricted.permissions),
			"permissions that allow nothing must count as restricted");

	return outcome;
}

TGTestOutcome TGGroupsDerivationTestDecodesSupergroupFullInfoWithInviteLink(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDSupergroupFullInfo *full = [TDSupergroupFullInfo objectWithJSON:TGGroupsDerivationSupergroupFullJSON()];

	TGTestExpectTrue(&outcome, full != nil, "a supergroupFullInfo object must decode");
	TGTestExpectEqualInteger(&outcome, full.memberCount, 41, "member_count must be read as an int32");
	TGTestExpectTrue(&outcome, [full.inviteLink.inviteLink isEqualToString:@"https://t.me/+sg"],
			"the nested invite link must decode");
	TGTestExpectEqualInteger(&outcome, full.inviteLink.pendingJoinRequestCount, 3,
			"the pending join request count of the invite link must be read");
	TGTestExpectTrue(&outcome, [full.mainProfileTab.rawJSON[@"@type"] isEqualToString:@"profileTabGifts"],
			"a profile tab must decode to its variant and keep its JSON");

	return outcome;
}

TGTestOutcome TGGroupsDerivationTestDecodesOwnershipPasswordTooFresh(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDCanTransferOwnershipResult *result = [TDCanTransferOwnershipResult objectWithJSON:TDFixtureJSON(@"canTransferOwnershipResultPasswordTooFresh", @{
		@"retry_after" : @600,
	})];

	TGTestExpectEqualInteger(&outcome, result.kind,
			TDCanTransferOwnershipResultKindCanTransferOwnershipResultPasswordTooFresh,
			"the too-fresh password result must decode to its kind");
	TGTestExpectEqualInteger(&outcome, ((TDCanTransferOwnershipResultPasswordTooFresh *)result).retryAfter, 600,
			"the retry delay must be read as an int32");

	return outcome;
}

TGTestOutcome TGGroupsDerivationTestDecodesReportOptionsAndTextPromptFromWire(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDReportChatResult *required = [TDReportChatResult objectWithJSON:TDFixtureJSON(@"reportChatResultOptionRequired", @{
		@"title" : @"Why?",
		@"options" : @[ TDFixtureJSON(@"reportOption", @{ @"id" : @"AQI=", @"text" : @"Spam"}) ],
	})];

	TGTestExpectEqualInteger(&outcome, required.kind, TDReportChatResultKindReportChatResultOptionRequired,
			"an option-required result must decode to its kind");
	TDReportChatResultOptionRequired *optionRequired = (TDReportChatResultOptionRequired *)required;
	TGTestExpectTrue(&outcome, [optionRequired.title isEqualToString:@"Why?"], "the title must be read");
	TGTestExpectEqualInteger(&outcome, optionRequired.options.count, 1, "the option array must decode");
	TDReportOption *option = optionRequired.options.firstObject;
	TGTestExpectTrue(&outcome, [option.text isEqualToString:@"Spam"], "the option text must be read");
	TGTestExpectTrue(&outcome, option.identifier.length == 2
			&& ((const uint8_t *)option.identifier.bytes)[0] == 1
			&& ((const uint8_t *)option.identifier.bytes)[1] == 2,
			"a base64 option id must decode to its bytes");

	TDReportChatResult *text = [TDReportChatResult objectWithJSON:TDFixtureJSON(@"reportChatResultTextRequired", @{
		@"option_id" : @"AQI=",
		@"is_optional" : @YES,
	})];

	TGTestExpectEqualInteger(&outcome, text.kind, TDReportChatResultKindReportChatResultTextRequired,
			"a text-required result must decode to its kind");
	TDReportChatResultTextRequired *textRequired = (TDReportChatResultTextRequired *)text;
	TGTestExpectEqualInteger(&outcome, textRequired.optionId.length, 2, "the text prompt option id must be bytes");
	TGTestExpectTrue(&outcome, textRequired.isOptional, "the optional flag must be read as a BOOL");

	return outcome;
}

TGTestOutcome TGGroupsDerivationTestBasicGroupInfoReadsTitleCountsAndStatus(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChat *chat = [TDChat objectWithJSON:TGGroupsDerivationChatJSON(@"Basic title",
		TGGroupsDerivationPermissionJSON(YES))];
	TDBasicGroup *group = [TDBasicGroup objectWithJSON:TGGroupsDerivationBasicGroupJSON()];
	TDBasicGroupFullInfo *full = [TDBasicGroupFullInfo objectWithJSON:TGGroupsDerivationBasicFullJSON()];
	NSDictionary *info = TGGroupsBasicGroupInfo(-200001, chat, full, group);

	TGTestExpectEqualLongLong(&outcome, [info[@"id"] longLongValue], -200001, "the id must be the requested chat id");
	TGTestExpectTrue(&outcome, [info[@"title"] isEqualToString:@"Basic title"], "the title must come from the chat");
	TGTestExpectTrue(&outcome, [info[@"description"] isEqualToString:@"basic description"],
			"the description must come from the full info");
	TGTestExpectTrue(&outcome, [info[@"isSupergroup"] boolValue] == NO, "a basic group is not a supergroup");
	TGTestExpectEqualInteger(&outcome, [info[@"memberCount"] integerValue], 12, "the member count must come from the group");
	TGTestExpectTrue(&outcome, [info[@"myStatus"] isEqualToString:@"creator"], "the creator status must map to creator");
	TGTestExpectTrue(&outcome, [info[@"inviteLink"] isEqualToString:@"https://t.me/+basic"],
			"the invite link must come from the full info");
	TGTestExpectTrue(&outcome, [info[@"canHideMembers"] boolValue], "canHideMembers must be read from the basic full info");
	TGTestExpectTrue(&outcome, ![info[@"hasRestrictedSendPermissions"] boolValue],
			"chat permissions that allow everything are not restricted");
	TGTestExpectEqualInteger(&outcome, [info[@"videoChatGroupCallId"] integerValue], 77,
			"the video chat group call id must come from the chat");

	return outcome;
}

TGTestOutcome TGGroupsDerivationTestSupergroupInfoReadsFlagsUsernamesAndCounts(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChat *chat = [TDChat objectWithJSON:TGGroupsDerivationChatJSON(@"Super title",
		TGGroupsDerivationPermissionJSON(YES))];
	TDSupergroup *group = [TDSupergroup objectWithJSON:TGGroupsDerivationSupergroupJSON()];
	TDSupergroupFullInfo *full = [TDSupergroupFullInfo objectWithJSON:TGGroupsDerivationSupergroupFullJSON()];
	NSDictionary *info = TGGroupsSupergroupInfo(-100066, chat, group, full);

	TGTestExpectTrue(&outcome, [info[@"isSupergroup"] boolValue], "a supergroup must be flagged as one");
	TGTestExpectTrue(&outcome, [info[@"isForum"] boolValue], "the forum flag must come from the supergroup");
	TGTestExpectTrue(&outcome, ![info[@"isChannel"] boolValue], "the channel flag must come from the supergroup");
	TGTestExpectTrue(&outcome, [info[@"myStatus"] isEqualToString:@"member"], "the member status must map to member");
	TGTestExpectEqualInteger(&outcome, [info[@"memberCount"] integerValue], 41, "the member count must come from the full info");
	TGTestExpectEqualInteger(&outcome, [info[@"adminCount"] integerValue], 3, "the admin count must come from the full info");
	TGTestExpectEqualInteger(&outcome, [info[@"restrictedCount"] integerValue], 2, "the restricted count must come from the full info");
	TGTestExpectEqualInteger(&outcome, [info[@"bannedCount"] integerValue], 1, "the banned count must come from the full info");
	TGTestExpectEqualInteger(&outcome, [info[@"slowModeDelay"] integerValue], 10, "the slow mode delay must come from the full info");
	TGTestExpectTrue(&outcome, [info[@"username"] isEqualToString:@"alpha"], "the username must be the first active one");
	TGTestExpectEqualInteger(&outcome, [info[@"activeUsernames"] count], 2, "all active usernames must be kept");
	TGTestExpectEqualInteger(&outcome, [info[@"disabledUsernames"] count], 1, "all disabled usernames must be kept");
	TGTestExpectTrue(&outcome, [info[@"editableUsername"] isEqualToString:@"alpha"], "the editable username must be kept");
	TGTestExpectEqualInteger(&outcome, [info[@"pendingJoinRequests"] integerValue], 3,
			"the pending join requests must come from the invite link");
	TGTestExpectEqualInteger(&outcome, [info[@"unrestrictBoostCount"] integerValue], 4,
			"the boost count must come from the full info");
	TGTestExpectEqualInteger(&outcome, [info[@"upgradedFromBasicGroup"] integerValue], 9,
			"the basic group the supergroup was upgraded from must be kept");
	TGTestExpectTrue(&outcome, [info[@"mainProfileTab"] isEqualToString:@"gifts"],
			"the main profile tab must be named without its prefix");
	TGTestExpectTrue(&outcome, [info[@"restrictionReason"] isEqualToString:@"reason text"],
			"the restriction reason must come from the supergroup");
	TGTestExpectEqualInteger(&outcome, [info[@"directMessagesStarCount"] integerValue], 5,
			"the paid message star count must come from the supergroup");

	return outcome;
}

TGTestOutcome TGGroupsDerivationTestSupergroupInfoUsesEmptyDefaultsWithoutLinkOrUsernames(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChat *chat = [TDChat objectWithJSON:TGGroupsDerivationChatJSON(@"Plain", TGGroupsDerivationPermissionJSON(YES))];
	TDSupergroup *group = [TDSupergroup objectWithJSON:TDFixtureJSON(@"supergroup", @{
		@"id" : @66,
		@"status" : TDFixtureJSON(@"chatMemberStatusMember", @{}),
	})];
	TDSupergroupFullInfo *full = [TDSupergroupFullInfo objectWithJSON:TDFixtureJSON(@"supergroupFullInfo", @{})];
	NSDictionary *info = TGGroupsSupergroupInfo(-100066, chat, group, full);

	TGTestExpectTrue(&outcome, [info[@"username"] isEqualToString:@""], "a missing username must read as an empty string");
	TGTestExpectEqualInteger(&outcome, [info[@"activeUsernames"] count], 0, "missing usernames must read as an empty list");
	TGTestExpectTrue(&outcome, [info[@"inviteLink"] isEqualToString:@""], "a missing invite link must read as an empty string");
	TGTestExpectEqualInteger(&outcome, [info[@"pendingJoinRequests"] integerValue], 0,
			"without an invite link there are no pending join requests");
	TGTestExpectTrue(&outcome, [info[@"description"] isEqualToString:@""], "a missing description must read as an empty string");
	TGTestExpectTrue(&outcome, [info[@"restrictionReason"] isEqualToString:@""],
			"a missing restriction must read as an empty reason");
	TGTestExpectTrue(&outcome, [info[@"mainProfileTab"] isEqualToString:@""], "a missing main profile tab must read as empty");
	TGTestExpectTrue(&outcome, [info[@"myStatus"] isEqualToString:@"member"], "the status must still map");

	return outcome;
}

TGTestOutcome TGGroupsDerivationTestRestrictedFlagFollowsEachSendPermission(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatPermissions *all = [TDChatPermissions objectWithJSON:TGGroupsDerivationPermissionJSON(YES)];
	TGTestExpectTrue(&outcome, !TGGroupsChatPermissionsRestricted(all),
			"permissions that allow every message kind must not be restricted");
	TGTestExpectTrue(&outcome, !TGGroupsChatPermissionsRestricted(nil), "missing permissions must not be restricted");

	NSArray *sendKeys = @[
		@"can_send_basic_messages", @"can_send_audios", @"can_send_documents", @"can_send_photos",
		@"can_send_videos", @"can_send_video_notes", @"can_send_voice_notes", @"can_send_polls",
		@"can_send_other_messages", @"can_add_link_previews",
	];
	for (NSString *key in sendKeys) {
		NSMutableDictionary *json = TGGroupsDerivationPermissionJSON(YES);
		json[key] = @NO;
		TDChatPermissions *one = [TDChatPermissions objectWithJSON:json];
		TGTestExpectTrue(&outcome, TGGroupsChatPermissionsRestricted(one),
				"denying any single send permission must count as restricted");
	}

	NSMutableDictionary *managing = TGGroupsDerivationPermissionJSON(YES);
	managing[@"can_change_info"] = @NO;
	TGTestExpectTrue(&outcome, !TGGroupsChatPermissionsRestricted([TDChatPermissions objectWithJSON:managing]),
			"a change-info permission is not a send permission and must not restrict sending");

	return outcome;
}

TGTestOutcome TGGroupsDerivationTestPermissionsEncodeFlagsIntoTypedObject(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSMutableDictionary *flags = [NSMutableDictionary dictionary];
	for (NSString *key in [TDChatPermissions flagNames])
		flags[key] = @YES;
	flags[@"can_send_polls"] = @NO;

	TDChatPermissions *permissions = TGGroupsChatPermissions(flags);
	TGTestExpectTrue(&outcome, permissions != nil, "the flags must encode into a chatPermissions object");
	TGTestExpectTrue(&outcome, !permissions.canSendPolls, "a flag set to NO must stay denied");
	TGTestExpectTrue(&outcome, permissions.canSendBasicMessages, "a flag set to YES must stay allowed");
	TGTestExpectTrue(&outcome, permissions.canCreateTopics, "the last flag in the list must be encoded too");

	return outcome;
}

TGTestOutcome TGGroupsDerivationTestAdministratorRightsEncodeFlagsIntoTypedObject(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSMutableDictionary *flags = [NSMutableDictionary dictionary];
	for (NSString *key in TGGroupsAdministratorRightKeys())
		flags[key] = @YES;
	flags[@"can_restrict_members"] = @NO;

	TDChatAdministratorRights *rights = TGGroupsAdministratorRights(flags);
	TGTestExpectTrue(&outcome, rights != nil, "the flags must encode into a chatAdministratorRights object");
	TGTestExpectTrue(&outcome, rights.canManageChat, "a flag set to YES must stay granted");
	TGTestExpectTrue(&outcome, !rights.canRestrictMembers, "a flag set to NO must stay withheld");

	return outcome;
}

TGTestOutcome TGGroupsDerivationTestMissingFlagsEncodeAsNothingAllowed(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatPermissions *permissions = TGGroupsChatPermissions(nil);
	TGTestExpectTrue(&outcome, TGGroupsChatPermissionsRestricted(permissions),
			"no flags at all must encode as permissions that allow nothing");
	TGTestExpectTrue(&outcome, !TGGroupsAdministratorRights(nil).canManageChat,
			"no flags at all must encode as no administrator rights");

	return outcome;
}
