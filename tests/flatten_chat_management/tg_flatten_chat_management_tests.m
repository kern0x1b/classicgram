#import "tg_flatten_chat_management_tests.h"
#import "../../src/Wire/Flatten/TGFlattenChatManagement.h"
#import "../../src/TDLibClient/TGChatManagementDerivation.h"
#import "../../src/Wire/TD/TDObject.h"
#import "TDChatAdministratorRights.h"
#import "TDChatEventAction.h"
#import "TDChatMemberStatus.h"
#import "TDChatPermissions.h"
#import "TGStrings.h"
#import <Foundation/Foundation.h>

static TDChatAdministratorRights *TGFlattenChatManagementTestRights(NSDictionary *fields) {
	NSMutableDictionary *json = [@{@"@type" : @"chatAdministratorRights"} mutableCopy];
	[json addEntriesFromDictionary:fields];
	return (TDChatAdministratorRights *)[TDObject objectWithJSON:json];
}

static TDChatPermissions *TGFlattenChatManagementTestPermissions(NSDictionary *fields) {
	NSMutableDictionary *json = [@{@"@type" : @"chatPermissions"} mutableCopy];
	[json addEntriesFromDictionary:fields];
	return (TDChatPermissions *)[TDObject objectWithJSON:json];
}

static TDChatMemberStatus *TGFlattenChatManagementTestStatus(NSString *type) {
	return (TDChatMemberStatus *)[TDObject objectWithJSON:@{@"@type" : type}];
}

TGTestOutcome TGFlattenChatManagementTestStatusNameMapsCreatorAndAdministrator(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGCMStatusName(TGFlattenChatManagementTestStatus(@"chatMemberStatusCreator")) isEqualToString:@"creator"],
			"chatMemberStatusCreator must map to the short display string creator");
	TGTestExpectTrue(&outcome,
			[TGCMStatusName(TGFlattenChatManagementTestStatus(@"chatMemberStatusAdministrator")) isEqualToString:@"administrator"],
			"chatMemberStatusAdministrator must map to the short display string administrator");

	return outcome;
}

TGTestOutcome TGFlattenChatManagementTestStatusNameFallsBackToMemberForOtherKnownStatuses(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSArray *knownFallbackStatuses = @[ @"chatMemberStatusMember", @"chatMemberStatusRestricted",
		@"chatMemberStatusLeft", @"chatMemberStatusBanned" ];
	for (NSString *type in knownFallbackStatuses) {
		TGTestExpectTrue(&outcome, [TGCMStatusName(TGFlattenChatManagementTestStatus(type)) isEqualToString:@"member"],
				"every TDLib chat-member status other than creator or administrator must map to member");
	}

	return outcome;
}

TGTestOutcome TGFlattenChatManagementTestStatusNameFallsBackToMemberForUnknownType(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			[TGCMStatusName(TGFlattenChatManagementTestStatus(@"chatMemberStatusSomeFutureStatus")) isEqualToString:@"member"],
			"a status type unknown to this build of the client must decode to nil and fall back to member, not crash");
	TGTestExpectTrue(&outcome, [TGCMStatusName(nil) isEqualToString:@"member"],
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

	TDChatMemberStatus *admin = (TDChatMemberStatus *)[TDObject objectWithJSON:@{
		@"@type" : @"chatMemberStatusAdministrator",
		@"rights" : @{@"@type" : @"chatAdministratorRights", @"can_pin_messages" : @YES, @"can_invite_users" : @YES},
	}];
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

static NSArray *TGFlattenChatManagementTestComposerKeys(void) {
	return @[ @"canSendPhotos", @"canSendVideos", @"canSendVideoNotes", @"canSendVoiceNotes",
		@"canSendAudios", @"canSendDocuments", @"canSendPolls", @"canSendOtherMessages" ];
}

TGTestOutcome TGFlattenChatManagementTestFlatComposerPermissionsAdminOrOwnerGrantsEverythingAndClearsSlowMode(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatPermissions *memberPermissionsAllFalse = TGFlattenChatManagementTestPermissions(@{
		@"can_send_photos" : @NO,
		@"can_send_polls" : @NO,
	});
	NSDictionary *flat = TGCMFlatComposerPermissions(memberPermissionsAllFalse, YES, NO, 30, 12.0);

	for (NSString *key in TGFlattenChatManagementTestComposerKeys())
		TGTestExpectTrue(&outcome, [flat[key] boolValue] == YES,
				"an admin or owner must bypass every per-type restriction regardless of the member permissions");
	TGTestExpectEqualInteger(&outcome, [flat[@"slowModeDelay"] integerValue], 0,
			"an admin or owner must never be reported as subject to slow mode");
	TGTestExpectEqualInteger(&outcome, [flat[@"slowModeSecondsRemaining"] integerValue], 0,
			"an admin or owner must never be reported as currently blocked by slow mode");
	TGTestExpectTrue(&outcome, [flat[@"isMember"] boolValue] == YES,
			"an admin or owner must be reported as a member even when the isMember argument is false");

	return outcome;
}

TGTestOutcome TGFlattenChatManagementTestFlatComposerPermissionsPlainMemberReadsEachKeyFromTheRawDict(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatPermissions *memberPermissions = TGFlattenChatManagementTestPermissions(@{
		@"can_send_photos" : @YES,
		@"can_send_videos" : @NO,
		@"can_send_video_notes" : @YES,
		@"can_send_voice_notes" : @NO,
		@"can_send_audios" : @YES,
		@"can_send_documents" : @NO,
		@"can_send_polls" : @YES,
		@"can_send_other_messages" : @NO,
	});
	NSDictionary *flat = TGCMFlatComposerPermissions(memberPermissions, NO, YES, 30, 12.4);

	TGTestExpectTrue(&outcome, [flat[@"canSendPhotos"] boolValue] == YES,
			"a plain member's canSendPhotos must read can_send_photos from the permissions");
	TGTestExpectTrue(&outcome, [flat[@"canSendVideos"] boolValue] == NO,
			"a plain member's canSendVideos must read can_send_videos from the permissions");
	TGTestExpectTrue(&outcome, [flat[@"canSendVideoNotes"] boolValue] == YES,
			"a plain member's canSendVideoNotes must read can_send_video_notes from the permissions");
	TGTestExpectTrue(&outcome, [flat[@"canSendVoiceNotes"] boolValue] == NO,
			"a plain member's canSendVoiceNotes must read can_send_voice_notes from the permissions");
	TGTestExpectTrue(&outcome, [flat[@"canSendAudios"] boolValue] == YES,
			"a plain member's canSendAudios must read can_send_audios from the permissions");
	TGTestExpectTrue(&outcome, [flat[@"canSendDocuments"] boolValue] == NO,
			"a plain member's canSendDocuments must read can_send_documents from the permissions");
	TGTestExpectTrue(&outcome, [flat[@"canSendPolls"] boolValue] == YES,
			"a plain member's canSendPolls must read can_send_polls from the permissions");
	TGTestExpectTrue(&outcome, [flat[@"canSendOtherMessages"] boolValue] == NO,
			"a plain member's canSendOtherMessages must read can_send_other_messages from the permissions");
	TGTestExpectEqualInteger(&outcome, [flat[@"slowModeDelay"] integerValue], 30,
			"a plain member's slowModeDelay must round-trip the given delay");
	TGTestExpectTrue(&outcome, [flat[@"isMember"] boolValue] == YES,
			"a plain member's isMember must round-trip the given membership flag");

	return outcome;
}

TGTestOutcome TGFlattenChatManagementTestFlatComposerPermissionsMissingOrNilMemberPermissionsIsAllFalse(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *flatNil = TGCMFlatComposerPermissions(nil, NO, NO, 0, 0);
	for (NSString *key in TGFlattenChatManagementTestComposerKeys())
		TGTestExpectTrue(&outcome, [flatNil[key] boolValue] == NO,
				"a nil member permissions object for a non-admin must flatten every per-type flag to false");
	TGTestExpectTrue(&outcome, [flatNil[@"isMember"] boolValue] == NO,
			"a non-admin who is not a member must flatten to isMember false");

	return outcome;
}

TGTestOutcome TGFlattenChatManagementTestFlatComposerPermissionsSlowModeSecondsRemainingIsRoundedUpAndClamped(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *fractional = TGCMFlatComposerPermissions(nil, NO, YES, 30, 4.2);
	TGTestExpectEqualInteger(&outcome, [fractional[@"slowModeSecondsRemaining"] integerValue], 5,
			"a fractional seconds-remaining value must be rounded up so the user never sees zero while still blocked");

	NSDictionary *negative = TGCMFlatComposerPermissions(nil, NO, YES, -5, -3.0);
	TGTestExpectEqualInteger(&outcome, [negative[@"slowModeDelay"] integerValue], 0,
			"a negative slow mode delay must be clamped to zero rather than reported as negative");
	TGTestExpectEqualInteger(&outcome, [negative[@"slowModeSecondsRemaining"] integerValue], 0,
			"a negative seconds-remaining value must be clamped to zero rather than reported as negative");

	return outcome;
}

static TDChatEventAction *TGFlattenChatManagementTestPromotion(NSDictionary *oldRights, NSDictionary *newRights) {
	NSDictionary *oldStatus = @{
		@"@type" : @"chatMemberStatusAdministrator",
		@"custom_title" : @"",
		@"can_be_edited" : @YES,
		@"rights" : TGFlattenChatManagementTestRights(oldRights).rawJSON,
	};
	NSDictionary *newStatus = @{
		@"@type" : @"chatMemberStatusAdministrator",
		@"custom_title" : @"",
		@"can_be_edited" : @YES,
		@"rights" : TGFlattenChatManagementTestRights(newRights).rawJSON,
	};
	return (TDChatEventAction *)[TDObject objectWithJSON:@{
		@"@type" : @"chatEventMemberPromoted",
		@"user_id" : @7,
		@"old_status" : oldStatus,
		@"new_status" : newStatus,
	}];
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
