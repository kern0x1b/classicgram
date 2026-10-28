#import "tg_flatten_chat_management_tests.h"
#import "../../src/Wire/Flatten/TGFlattenChatManagement.h"
#import "../../src/Wire/TD/TDObject.h"
#import "TDChatAdministratorRights.h"
#import "TDChatEventAction.h"
#import "TDChatMemberStatus.h"
#import "TDChatPermissions.h"
#import "TGStrings.h"
#import <Foundation/Foundation.h>

static NSArray *TGFlattenChatManagementTestRightKeys(void) {
	return @[ @"canManageChat", @"canChangeInfo", @"canPostMessages", @"canEditMessages",
		@"canDeleteMessages", @"canInviteUsers", @"canRestrictMembers", @"canPinMessages",
		@"canManageTopics", @"canPromoteMembers", @"canManageVideoChats", @"canPostStories",
		@"canEditStories", @"canDeleteStories" ];
}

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

TGTestOutcome TGFlattenChatManagementTestFlatRightsOwnerGrantsAllRightsExceptAnonymousWhichReadsRawDict(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatAdministratorRights *rightsWithAnonymousTrue = TGFlattenChatManagementTestRights(@{
		@"can_pin_messages" : @NO,
		@"can_invite_users" : @NO,
		@"is_anonymous" : @YES,
	});
	NSDictionary *flatAnonymousTrue = TGCMFlatRights(rightsWithAnonymousTrue, YES, NO, YES, @"Owner");
	for (NSString *key in TGFlattenChatManagementTestRightKeys())
		TGTestExpectTrue(&outcome, [flatAnonymousTrue[key] boolValue] == YES,
				"an owner must be granted every right regardless of what the rights object says");
	TGTestExpectTrue(&outcome, [flatAnonymousTrue[@"isAnonymous"] boolValue] == YES,
			"isAnonymous is special-cased for owners: it must read the anonymous argument");
	TGTestExpectTrue(&outcome, [flatAnonymousTrue[@"isOwner"] boolValue] == YES,
			"isOwner must reflect the isOwner argument");
	TGTestExpectTrue(&outcome, [flatAnonymousTrue[@"isAdministrator"] boolValue] == YES,
			"an owner must always be reported as an administrator too");
	TGTestExpectTrue(&outcome, [flatAnonymousTrue[@"isMember"] boolValue] == YES,
			"an owner must always be reported as a member too");

	NSDictionary *flatAnonymousFalse = TGCMFlatRights(rightsWithAnonymousTrue, YES, NO, NO, @"Owner");
	TGTestExpectTrue(&outcome, [flatAnonymousFalse[@"isAnonymous"] boolValue] == NO,
			"when the owner is not anonymous, isAnonymous must be false even if the rights object says otherwise");
	for (NSString *key in TGFlattenChatManagementTestRightKeys())
		TGTestExpectTrue(&outcome, [flatAnonymousFalse[key] boolValue] == YES,
				"every other right must still be granted true for an owner even when isAnonymous is false");

	return outcome;
}

TGTestOutcome TGFlattenChatManagementTestFlatRightsAdministratorReflectsPartialRightsDict(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatAdministratorRights *partialRights = TGFlattenChatManagementTestRights(@{
		@"can_pin_messages" : @YES,
		@"can_invite_users" : @YES,
		@"is_anonymous" : @YES,
	});
	NSDictionary *flat = TGCMFlatRights(partialRights, NO, YES, YES, @"Mod");

	TGTestExpectTrue(&outcome, [flat[@"canPinMessages"] boolValue] == YES,
			"a right true on the rights object must flatten to true for an administrator");
	TGTestExpectTrue(&outcome, [flat[@"canInviteUsers"] boolValue] == YES,
			"a right true on the rights object must flatten to true for an administrator");
	TGTestExpectTrue(&outcome, [flat[@"isAnonymous"] boolValue] == YES,
			"isAnonymous for a non-owner administrator must read the rights object");
	TGTestExpectTrue(&outcome, [flat[@"canManageChat"] boolValue] == NO,
			"a right the rights object leaves false must flatten to false for a non-owner");
	TGTestExpectTrue(&outcome, [flat[@"canDeleteStories"] boolValue] == NO,
			"a right the rights object leaves false must flatten to false for a non-owner");
	TGTestExpectTrue(&outcome, [flat[@"isOwner"] boolValue] == NO,
			"isOwner must be false for a plain administrator");
	TGTestExpectTrue(&outcome, [flat[@"isAdministrator"] boolValue] == YES,
			"isAdministrator must reflect the isAdministrator argument");
	TGTestExpectTrue(&outcome, [flat[@"isMember"] boolValue] == YES,
			"an administrator must also be reported as a member");
	TGTestExpectTrue(&outcome, [flat[@"customTitle"] isEqualToString:@"Mod"],
			"the custom title must round-trip for an administrator");

	return outcome;
}

TGTestOutcome TGFlattenChatManagementTestFlatRightsPlainMemberIsAllFalse(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *flat = TGCMFlatRights(nil, NO, NO, NO, @"");

	for (NSString *key in TGFlattenChatManagementTestRightKeys())
		TGTestExpectTrue(&outcome, [flat[key] boolValue] == NO,
				"a plain member with no rights object must have every right false");
	TGTestExpectTrue(&outcome, [flat[@"isAnonymous"] boolValue] == NO,
			"a plain member must not be anonymous");
	TGTestExpectTrue(&outcome, [flat[@"isOwner"] boolValue] == NO,
			"isOwner must be false for a plain member");
	TGTestExpectTrue(&outcome, [flat[@"isAdministrator"] boolValue] == NO,
			"isAdministrator must be false for a plain member");
	TGTestExpectTrue(&outcome, [flat[@"isMember"] boolValue] == NO,
			"isMember must reflect the isOwner/isAdministrator arguments, not default true");

	return outcome;
}

TGTestOutcome TGFlattenChatManagementTestFlatRightsMissingRightsDictDoesNotCrash(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *flatOwnerNilRights = TGCMFlatRights(nil, YES, YES, NO, @"Owner");
	for (NSString *key in TGFlattenChatManagementTestRightKeys())
		TGTestExpectTrue(&outcome, [flatOwnerNilRights[key] boolValue] == YES,
				"an owner with no rights object must still be granted every ordinary right");
	TGTestExpectTrue(&outcome, [flatOwnerNilRights[@"isAnonymous"] boolValue] == NO,
			"an owner with no rights object and no anonymity must read isAnonymous as false rather than crash");

	NSDictionary *flatAdminNilRights = TGCMFlatRights(nil, NO, YES, NO, @"Mod");
	for (NSString *key in TGFlattenChatManagementTestRightKeys())
		TGTestExpectTrue(&outcome, [flatAdminNilRights[key] boolValue] == NO,
				"a non-owner administrator with no rights object must have every right false");

	return outcome;
}

TGTestOutcome TGFlattenChatManagementTestFlatRightsCustomTitleHandling(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSDictionary *flatWithTitle = TGCMFlatRights(nil, NO, YES, NO, @"Founder");
	TGTestExpectTrue(&outcome, [flatWithTitle[@"customTitle"] isEqualToString:@"Founder"],
			"a present custom title string must round-trip unchanged");

	NSDictionary *flatWithNilTitle = TGCMFlatRights(nil, NO, YES, NO, nil);
	TGTestExpectTrue(&outcome, [flatWithNilTitle[@"customTitle"] isEqualToString:@""],
			"a nil custom title must flatten to an empty string, not nil or NSNull");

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
