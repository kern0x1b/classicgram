#import "tg_flatten_chat_management_tests.h"
#import "TDFixtures.h"
#import "../../src/Wire/Flatten/TGFlattenChatManagement.h"
#import "../../src/TDLibClient/TGChatManagementDerivation.h"
#import "../../src/Wire/TD/TDObject.h"
#import "TDChatAdministratorRights.h"
#import "TDChatEventAction.h"
#import "TDChatMemberStatus.h"
#import "TDChatPermissions.h"
#import "TGStrings.h"
#import <Foundation/Foundation.h>
#include "TGChatEventCoverageRows.inc"

static TDChatAdministratorRights *TGFlattenChatManagementTestRights(NSDictionary *fields) {
	NSMutableDictionary *json = [TDFixtureJSON(@"chatAdministratorRights", @{}) mutableCopy];
	[json addEntriesFromDictionary:fields];
	return (TDChatAdministratorRights *)[TDObject objectWithJSON:json];
}

static TDChatMemberStatus *TGFlattenChatManagementTestStatus(NSString *type) {
	return (TDChatMemberStatus *)[TDObject objectWithJSON:@{@"@type" : type}];
}

TGTestOutcome TGFlattenChatManagementTestStatusNameMapsCreatorAndAdministrator(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			TGCMStatusKind(TGFlattenChatManagementTestStatus(@"chatMemberStatusCreator")) == TDChatMemberStatusKindChatMemberStatusCreator,
			"chatMemberStatusCreator must map to the short display string creator");
	TGTestExpectTrue(&outcome,
			TGCMStatusKind(TGFlattenChatManagementTestStatus(@"chatMemberStatusAdministrator")) == TDChatMemberStatusKindChatMemberStatusAdministrator,
			"chatMemberStatusAdministrator must map to the short display string administrator");

	return outcome;
}

TGTestOutcome TGFlattenChatManagementTestStatusNameFallsBackToMemberForOtherKnownStatuses(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *knownFallbackStatuses = @[ @"chatMemberStatusMember", @"chatMemberStatusRestricted",
		@"chatMemberStatusLeft", @"chatMemberStatusBanned" ];
	for (NSString *type in knownFallbackStatuses) {
		TGTestExpectTrue(&outcome, TGCMStatusKind(TGFlattenChatManagementTestStatus(type)) == TDChatMemberStatusKindChatMemberStatusMember,
				"every TDLib chat-member status other than creator or administrator must map to member");
	}

	return outcome;
}

TGTestOutcome TGFlattenChatManagementTestStatusNameFallsBackToMemberForUnknownType(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			TGCMStatusKind(TGFlattenChatManagementTestStatus(@"chatMemberStatusSomeFutureStatus")) == TDChatMemberStatusKindChatMemberStatusMember,
			"a status type unknown to this build of the client must decode to nil and fall back to member, not crash");
	TGTestExpectTrue(&outcome, TGCMStatusKind(nil) == TDChatMemberStatusKindChatMemberStatusMember,
			"a missing status must fall back to member");

	return outcome;
}

TGTestOutcome TGFlattenChatManagementTestRightsOwnerIsEveryFlagButHasNoRightsObject(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatMemberStatus *owner = TGFlattenChatManagementTestStatus(@"chatMemberStatusCreator");
	TGTestExpectTrue(&outcome, TGChatMemberIsOwner(owner), "a creator must be reported as the owner");
	TGTestExpectTrue(&outcome, TGChatMemberIsAdministrator(owner), "an owner must also count as an administrator");
	TGTestExpectTrue(&outcome, TGChatMemberIsMember(owner), "an owner must also count as a member");
	TGTestExpectTrue(&outcome, TGChatMemberRights(owner) == nil,
		"a creator carries no administrator rights object, so every right reads through the owner flag");

	return outcome;
}

TGTestOutcome TGFlattenChatManagementTestRightsAdministratorExposesItsRightsObject(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatMemberStatus *admin = (TDChatMemberStatus *)[TDObject objectWithJSON:TDFixtureJSON(@"chatMemberStatusAdministrator", @{
		@"rights" : TDFixtureJSON(@"chatAdministratorRights", @{ @"can_pin_messages" : @YES, @"can_invite_users" : @YES}),
	})];
	TGTestExpectTrue(&outcome, !TGChatMemberIsOwner(admin), "an administrator must not be reported as the owner");
	TGTestExpectTrue(&outcome, TGChatMemberIsAdministrator(admin), "an administrator must be reported as an administrator");
	TGTestExpectTrue(&outcome, TGChatMemberIsMember(admin), "an administrator must also be reported as a member");
	TGTestExpectTrue(&outcome, TGChatMemberRights(admin).canPinMessages,
		"a right true on the rights object must read true for an administrator");
	TGTestExpectTrue(&outcome, !TGChatMemberRights(admin).canManageChat,
		"a right the rights object leaves false must read false for an administrator");

	return outcome;
}

TGTestOutcome TGFlattenChatManagementTestRightsPlainMemberAndMissingStatusHaveNoRights(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatMemberStatus *member = TGFlattenChatManagementTestStatus(@"chatMemberStatusMember");
	TDChatMemberStatus *banned = TGFlattenChatManagementTestStatus(@"chatMemberStatusBanned");
	TGTestExpectTrue(&outcome, TGChatMemberIsMember(member), "a plain member must be reported as a member");
	TGTestExpectTrue(&outcome, !TGChatMemberIsMember(banned), "a banned user must not be reported as a member");
	TGTestExpectTrue(&outcome, !TGChatMemberIsOwner(member) && !TGChatMemberIsAdministrator(member),
		"a plain member must be neither the owner nor an administrator");
	TGTestExpectTrue(&outcome, TGChatMemberRights(member) == nil, "a plain member has no rights object");
	TGTestExpectTrue(&outcome, !TGChatMemberIsOwner(nil) && !TGChatMemberIsMember(nil) && TGChatMemberRights(nil) == nil,
		"a missing status must read as no owner, no member and no rights rather than crash");

	return outcome;
}

TGTestOutcome TGFlattenChatManagementTestAllPermissionsGrantEveryFlag(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *flags = [TGChatAllPermissions() flagDictionary];
	for (NSString *key in [TDChatPermissions flagNames])
		TGTestExpectTrue(&outcome, [flags[key] boolValue] == YES,
			"the privileged permissions object must grant every flag, so an admin or owner bypasses every restriction");

	return outcome;
}

TGTestOutcome TGFlattenChatManagementTestSlowModeSecondsLeftRoundsUpAndClamps(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectEqualInteger(&outcome, TGChatSlowModeSecondsLeft(4.2), 5,
		"a fractional seconds-remaining value must be rounded up so the user never sees zero while still blocked");
	TGTestExpectEqualInteger(&outcome, TGChatSlowModeSecondsLeft(12.4), 13,
		"any fraction must round the seconds-remaining value up");
	TGTestExpectEqualInteger(&outcome, TGChatSlowModeSecondsLeft(-3.0), 0,
		"a negative seconds-remaining value must be clamped to zero rather than reported as negative");
	TGTestExpectEqualInteger(&outcome, TGChatSlowModeSecondsLeft(0), 0,
		"no seconds remaining must stay zero");

	return outcome;
}

static TDChatEventAction *TGFlattenChatManagementTestPromotion(NSDictionary *oldRights, NSDictionary *newRights) {
	NSDictionary *oldStatus = TDFixtureJSON(@"chatMemberStatusAdministrator", @{
		@"can_be_edited" : @YES,
		@"rights" : TGFlattenChatManagementTestRights(oldRights).rawJSON,
	});
	NSDictionary *newStatus = TDFixtureJSON(@"chatMemberStatusAdministrator", @{
		@"can_be_edited" : @YES,
		@"rights" : TGFlattenChatManagementTestRights(newRights).rawJSON,
	});
	return (TDChatEventAction *)[TDObject objectWithJSON:TDFixtureJSON(@"chatEventMemberPromoted", @{
		@"user_id" : @7,
		@"old_status" : oldStatus,
		@"new_status" : newStatus,
	})];
}

TGTestOutcome TGFlattenChatManagementTestEventLogCountsOnlyRightsThatActuallyChanged(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *pinning = @{@"can_pin_messages" : @YES};
	NSDictionary *pinningAndInviting = @{@"can_pin_messages" : @YES, @"can_invite_users" : @YES};
	NSString *unchanged = TGStr_ChatEvents_ChangedAdminRights(@"Actor", @"Target");

	TGTestExpectTrue(&outcome,
			[TGCMEventText(TGFlattenChatManagementTestPromotion(pinning, pinning), @"Actor", @"Target") isEqualToString:unchanged],
			"an admin whose rights are identical before and after must read as the generic rights change");
	TGTestExpectTrue(&outcome,
			![TGCMEventText(TGFlattenChatManagementTestPromotion(@{}, pinningAndInviting), @"Actor", @"Target") isEqualToString:unchanged],
			"two rights that differ must produce a counted change, not the generic one");
	TGTestExpectTrue(&outcome,
			[TGCMEventText(TGFlattenChatManagementTestPromotion(pinningAndInviting, pinning), @"Actor", @"Target") isEqualToString:
				TGCMEventText(TGFlattenChatManagementTestPromotion(@{}, pinning), @"Actor", @"Target")],
			"a single right changing in either direction must produce the same counted change");

	return outcome;
}

static NSString *TGFlattenChatManagementTestExpectedText(NSDictionary *row, NSString *target) {
	NSMutableArray *arguments = [NSMutableArray array];
	if ([row[@"actor"] boolValue])
		[arguments addObject:@"Actor"];
	if ([row[@"target"] boolValue])
		[arguments addObject:target];
	if (row[@"text"])
		[arguments addObject:row[@"text"]];
	NSString *format = TGLocalizedString([@"ChatEvents." stringByAppendingString:row[@"key"]]);
	switch (arguments.count) {
		case 1: return [NSString stringWithFormat:format, arguments[0]];
		case 2: return [NSString stringWithFormat:format, arguments[0], arguments[1]];
		case 3: return [NSString stringWithFormat:format, arguments[0], arguments[1], arguments[2]];
		default: return format;
	}
}

TGTestOutcome TGFlattenChatManagementTestEveryCoveredActionMapsToItsKey(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *rows = TGChatEventCoverageRows();
	TGTestExpectTrue(&outcome, rows.count > 0, "the coverage table must list the covered chat event actions");
	for (NSDictionary *row in rows) {
		TDChatEventAction *action = (TDChatEventAction *)[TDObject objectWithJSON:row[@"action"]];
		NSString *expected = TGFlattenChatManagementTestExpectedText(row, @"Target");
		NSString *actual = TGCMEventText(action, @"Actor", @"Target");
		if (![actual isEqualToString:expected])
			fprintf(stdout, "       %s renders \"%s\", expected \"%s\"\n",
					[row[@"action"][@"@type"] UTF8String], [actual UTF8String], [expected UTF8String]);
		TGTestExpectTrue(&outcome, [actual isEqualToString:expected],
				"a covered chat event action must render the text of the key the spec names for it");
	}

	return outcome;
}

TGTestOutcome TGFlattenChatManagementTestUnresolvedTargetShowsTheDeclaredMemberText(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *unresolved = TGStr_ChatEvents_UnknownMemberName();
	for (NSDictionary *row in TGChatEventCoverageRows()) {
		if (![row[@"target"] boolValue])
			continue;
		TDChatEventAction *action = (TDChatEventAction *)[TDObject objectWithJSON:row[@"action"]];
		NSString *expected = TGFlattenChatManagementTestExpectedText(row, unresolved);
		TGTestExpectTrue(&outcome, [TGCMEventText(action, @"Actor", nil) isEqualToString:expected],
				"an event whose target is not resolved must render the declared unknown-member text in its target place");
	}

	return outcome;
}

TGTestOutcome TGFlattenChatManagementTestUnsupportedAndFutureActionsShowTheDeclaredUnknownText(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSString *unknownText = TGStr_ChatEvents_UnknownAction();
	for (NSDictionary *row in TGChatEventCoverageRows()) {
		if (![row[@"key"] isEqualToString:@"UnknownAction"])
			continue;
		TDChatEventAction *action = (TDChatEventAction *)[TDObject objectWithJSON:row[@"action"]];
		TGTestExpectTrue(&outcome, [TGCMEventText(action, @"Actor", @"Target") isEqualToString:unknownText],
				"an action listed as unsupported in tools/chat_events/spec.lua must render the declared unknown-action text");
	}
	TDChatEventAction *future = (TDChatEventAction *)[TDObject objectWithJSON:@{@"@type" : @"chatEventSomeFutureAction"}];
	TGTestExpectTrue(&outcome, [TGCMEventText(future, @"Actor", @"Target") isEqualToString:unknownText],
			"a chat event action this build does not know must render the declared unknown-action text");

	return outcome;
}
