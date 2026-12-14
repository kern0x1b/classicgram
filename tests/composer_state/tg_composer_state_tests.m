#import "tg_composer_state_tests.h"
#import "../../src/Wire/Flatten/TGChatComposerState.h"
#import "../../src/TDLibClient/TGChatManagementDerivation.h"
#import "TDLib.h"
#import <Foundation/Foundation.h>

TGTestOutcome TGComposerStateTestNilPermissionsGiveNoAttachmentFlagsEvenWhenSendingIsAllowed(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGChatComposerState *allowed = [TGChatComposerState stateWithCanSend:YES isChannel:NO permissions:nil
												slowModeSecondsRemaining:0
																isMember:YES
															 topicClosed:NO];
	TGTestExpectTrue(&outcome, allowed.canSendPhotos == NO,
		"with no member permissions, a regular member has no attachment flags even when canSend is true");
	TGTestExpectTrue(&outcome, allowed.canSendVideos == NO,
		"with no member permissions, a regular member has no attachment flags even when canSend is true");
	TGTestExpectTrue(&outcome, allowed.canSendOtherMessages == NO,
		"with no member permissions, a regular member has no attachment flags even when canSend is true");
	TGTestExpectTrue(&outcome, allowed.canPost == YES,
		"canSend must still be reported as the posting flag");
	TGTestExpectTrue(&outcome, allowed.slowModeBlocked == NO,
		"with no slow mode seconds left, slow mode must not block");

	return outcome;
}

TGTestOutcome TGComposerStateTestExplicitPermissionsDriveEveryAttachmentFlag(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	NSMutableDictionary *flags = [NSMutableDictionary dictionary];
	for (NSString *name in [TDChatPermissions flagNames])
		flags[name] = @NO;
	flags[@"can_send_videos"] = @YES;
	flags[@"can_send_other_messages"] = @YES;
	TDChatPermissions *permissions = [TDChatPermissions objectWithFlags:flags];
	TGChatComposerState *state = [TGChatComposerState stateWithCanSend:YES isChannel:NO permissions:permissions
											  slowModeSecondsRemaining:0
															  isMember:YES
														   topicClosed:NO];

	TGTestExpectTrue(&outcome, state.canSendPhotos == NO,
		"a false photo permission must be honoured even when canSend is true");
	TGTestExpectTrue(&outcome, state.canSendVideos == YES,
		"a true video permission must be honoured");
	TGTestExpectTrue(&outcome, state.canSendPolls == NO,
		"a false poll permission must be honoured");
	TGTestExpectTrue(&outcome, state.canSendOtherMessages == YES,
		"a true other-messages permission must be honoured");
	TGTestExpectTrue(&outcome, state.canSendVideoNotes == NO,
		"an unset video-note permission must read as false");

	return outcome;
}

TGTestOutcome TGComposerStateTestPrivilegedPermissionsGrantEveryFlag(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGChatComposerState *owner = [TGChatComposerState stateWithCanSend:YES isChannel:NO
														   permissions:TGChatAllPermissions()
											  slowModeSecondsRemaining:0
															  isMember:YES
														   topicClosed:NO];
	TGTestExpectTrue(&outcome, owner.canSendPhotos && owner.canSendVideoNotes && owner.canSendAudios && owner.canSendDocuments && owner.canSendPolls && owner.canSendOtherMessages && owner.canSendVoiceNotes && owner.canSendVideos,
		"all permissions must grant every attachment flag");

	return outcome;
}

TGTestOutcome TGComposerStateTestSlowModeBlockedReflectsSecondsRemaining(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGChatComposerState *waiting = [TGChatComposerState stateWithCanSend:YES isChannel:NO permissions:nil
												slowModeSecondsRemaining:12
																isMember:YES
															 topicClosed:NO];
	TGTestExpectEqualInteger(&outcome, waiting.slowModeSecondsRemaining, 12,
		"slowModeSecondsRemaining must round-trip");
	TGTestExpectTrue(&outcome, waiting.slowModeBlocked == YES,
			"a positive slowModeSecondsRemaining must report slowModeBlocked as true");

	TGChatComposerState *clear = [TGChatComposerState stateWithCanSend:YES isChannel:NO permissions:nil
											  slowModeSecondsRemaining:0
															  isMember:YES
														   topicClosed:NO];
	TGTestExpectTrue(&outcome, clear.slowModeBlocked == NO,
		"a zero slowModeSecondsRemaining must report slowModeBlocked as false");

	return outcome;
}

TGTestOutcome TGComposerStateTestTopicClosedPassesThrough(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGChatComposerState *withoutTopic = [TGChatComposerState stateWithCanSend:YES isChannel:NO permissions:nil
													 slowModeSecondsRemaining:0
																	 isMember:YES
																  topicClosed:NO];
	TGTestExpectTrue(&outcome, withoutTopic.topicClosed == NO,
		"a topic that is not closed must report topicClosed as false");

	TGChatComposerState *closedState = [TGChatComposerState stateWithCanSend:NO isChannel:NO permissions:nil
													slowModeSecondsRemaining:0
																	isMember:YES
																 topicClosed:YES];
	TGTestExpectTrue(&outcome, closedState.topicClosed == YES,
		"a closed topic must report topicClosed as true");

	return outcome;
}

TGTestOutcome TGComposerStateTestIsMemberPassesThrough(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGChatComposerState *visitor = [TGChatComposerState stateWithCanSend:NO isChannel:YES permissions:nil
												slowModeSecondsRemaining:0
																isMember:NO
															 topicClosed:NO];
	TGTestExpectTrue(&outcome, visitor.isMember == NO,
		"isMember false must be reported as false");

	TGChatComposerState *member = [TGChatComposerState stateWithCanSend:NO isChannel:YES permissions:nil
											   slowModeSecondsRemaining:0
															   isMember:YES
															topicClosed:NO];
	TGTestExpectTrue(&outcome, member.isMember == YES,
		"isMember true must be reported as true");

	return outcome;
}
