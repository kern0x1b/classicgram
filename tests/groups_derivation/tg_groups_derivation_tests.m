#import "tg_groups_derivation_tests.h"
#import "TDFixtures.h"
#import <Foundation/Foundation.h>
#import "TGGroupsDerivation.h"
#import "TDChat.h"
#import "TDChatPermissions.h"
#import "TDChatMemberStatus.h"
#import "TDChatMemberStatusRestricted.h"
#import "TDChatMemberStatusAdministrator.h"
#import "TDChatMemberStatusCreator.h"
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
	for (NSString *key in [TDChatAdministratorRights flagNames])
		flags[key] = @YES;
	flags[@"can_restrict_members"] = @NO;

	TDChatAdministratorRights *rights = TGGroupsAdministratorRights(flags);
	TGTestExpectTrue(&outcome, rights != nil, "the flags must encode into a chatAdministratorRights object");
	TGTestExpectTrue(&outcome, rights.canManageChat, "a flag set to YES must stay granted");
	TGTestExpectTrue(&outcome, !rights.canRestrictMembers, "a flag set to NO must stay withheld");

	return outcome;
}

static NSMutableDictionary *TGGroupsDerivationAdministratorRightsJSON(BOOL value) {
	NSMutableDictionary *json = [NSMutableDictionary dictionaryWithObject:@"chatAdministratorRights" forKey:@"@type"];
	for (NSString *key in [TDChatAdministratorRights flagNames])
		json[key] = @(value);
	return json;
}

TGTestOutcome TGGroupsDerivationTestCreatorGetsEveryAdministratorRightAndKeepsAnonymity(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatMemberStatus *anonymous = [TDChatMemberStatus objectWithJSON:TDFixtureJSON(@"chatMemberStatusCreator", @{
		@"is_member" : @YES,
		@"is_anonymous" : @YES,
		@"custom_title" : @"",
	})];
	TGTestExpectTrue(&outcome, anonymous != nil, "a creator status must decode");
	NSDictionary *flags = TGGroupsAdministratorRightFlags(anonymous);
	for (NSString *key in TGGroupsAdministratorRightKeys()) {
		if ([key isEqualToString:@"is_anonymous"])
			continue;
		TGTestExpectTrue(&outcome, [flags[key] boolValue], "a creator must hold every administrator right");
	}
	TGTestExpectTrue(&outcome, [flags[@"is_anonymous"] boolValue], "a creator that is anonymous must be flagged anonymous");

	TDChatMemberStatus *named = [TDChatMemberStatus objectWithJSON:TDFixtureJSON(@"chatMemberStatusCreator", @{
		@"is_member" : @YES,
		@"is_anonymous" : @NO,
		@"custom_title" : @"",
	})];
	TGTestExpectTrue(&outcome, ![TGGroupsAdministratorRightFlags(named)[@"is_anonymous"] boolValue],
			"a creator that is not anonymous must not be flagged anonymous");

	return outcome;
}

TGTestOutcome TGGroupsDerivationTestAdministratorRightFlagsReadItsRights(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSMutableDictionary *rights = TGGroupsDerivationAdministratorRightsJSON(YES);
	rights[@"can_restrict_members"] = @NO;
	TDChatMemberStatus *status = [TDChatMemberStatus objectWithJSON:TDFixtureJSON(@"chatMemberStatusAdministrator", @{
		@"custom_title" : @"",
		@"can_be_edited" : @NO,
		@"rights" : rights,
	})];
	TGTestExpectTrue(&outcome, status != nil, "an administrator status must decode");
	NSDictionary *flags = TGGroupsAdministratorRightFlags(status);
	TGTestExpectTrue(&outcome, [flags[@"can_manage_chat"] boolValue],
			"a granted administrator right must be reported as granted");
	TGTestExpectTrue(&outcome, ![flags[@"can_restrict_members"] boolValue],
			"a withheld administrator right must be reported as withheld");

	return outcome;
}

TGTestOutcome TGGroupsDerivationTestNonAdministratorsHoldNoRightFlags(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatMemberStatus *member = [TDChatMemberStatus objectWithJSON:TDFixtureJSON(@"chatMemberStatusMember", @{})];
	TGTestExpectTrue(&outcome, member != nil, "a member status must decode");
	NSDictionary *flags = TGGroupsAdministratorRightFlags(member);
	for (NSString *key in TGGroupsAdministratorRightKeys())
		TGTestExpectTrue(&outcome, ![flags[key] boolValue], "a plain member must hold no administrator right");

	return outcome;
}

TGTestOutcome TGGroupsDerivationTestCanBeEditedOnlyForEditableAdministrators(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatMemberStatus *editable = [TDChatMemberStatus objectWithJSON:TDFixtureJSON(@"chatMemberStatusAdministrator", @{
		@"custom_title" : @"",
		@"can_be_edited" : @YES,
		@"rights" : TGGroupsDerivationAdministratorRightsJSON(NO),
	})];
	TDChatMemberStatus *locked = [TDChatMemberStatus objectWithJSON:TDFixtureJSON(@"chatMemberStatusAdministrator", @{
		@"custom_title" : @"",
		@"can_be_edited" : @NO,
		@"rights" : TGGroupsDerivationAdministratorRightsJSON(NO),
	})];
	TDChatMemberStatus *creator = [TDChatMemberStatus objectWithJSON:TDFixtureJSON(@"chatMemberStatusCreator", @{
		@"is_member" : @YES,
		@"is_anonymous" : @NO,
		@"custom_title" : @"",
	})];
	TDChatMemberStatus *member = [TDChatMemberStatus objectWithJSON:TDFixtureJSON(@"chatMemberStatusMember", @{})];

	TGTestExpectTrue(&outcome, TGGroupsCanBeEdited(editable), "an administrator marked editable must be editable");
	TGTestExpectTrue(&outcome, !TGGroupsCanBeEdited(locked), "an administrator not marked editable must not be editable");
	TGTestExpectTrue(&outcome, !TGGroupsCanBeEdited(creator), "a creator must not be editable");
	TGTestExpectTrue(&outcome, !TGGroupsCanBeEdited(member), "a plain member must not be editable");

	return outcome;
}

TGTestOutcome TGGroupsDerivationTestMissingFlagsAreRefused(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGGroupsChatPermissions(nil) == nil,
			"no flags at all must be refused as a decode fault, not encoded as permissions that allow nothing");
	TGTestExpectTrue(&outcome, TGGroupsAdministratorRights(nil) == nil,
			"no flags at all must be refused as a decode fault, not encoded as no administrator rights");

	return outcome;
}
