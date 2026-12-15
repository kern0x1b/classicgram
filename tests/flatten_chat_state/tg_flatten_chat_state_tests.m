#import "tg_flatten_chat_state_tests.h"
#import "../../src/Wire/Flatten/TGFlattenChatState.h"
#import "TDNotificationSettingsScope.h"
#import <Foundation/Foundation.h>

TGTestOutcome TGFlattenChatStateTestScopeForChatFlagsMapsChannelGroupAndPrivate(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome,
			TGScopeForChatFlags(YES, YES) == TDNotificationSettingsScopeKindNotificationSettingsScopeChannelChats,
			"a broadcast channel must use the channels scope even though it is also a group");
	TGTestExpectTrue(&outcome,
			TGScopeForChatFlags(NO, YES) == TDNotificationSettingsScopeKindNotificationSettingsScopeGroupChats,
			"a basic group or non-channel supergroup must use the groups scope");
	TGTestExpectTrue(&outcome,
			TGScopeForChatFlags(NO, NO) == TDNotificationSettingsScopeKindNotificationSettingsScopePrivateChats,
			"a private or secret chat must use the private scope");

	return outcome;
}

TGTestOutcome TGFlattenChatStateTestEffectiveChatMutedUsesScopeDefaultWhenUseDefaultIsTrue(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGEffectiveChatMuted(YES, 0, 3600),
			"when use_default_mute_for is true, a muted scope default must make the chat muted "
			"even though the chat's own mute_for is 0");
	TGTestExpectTrue(&outcome, !TGEffectiveChatMuted(YES, 3600, 0),
			"when use_default_mute_for is true, an unmuted scope default must leave the chat "
			"unmuted even though the chat's own stale mute_for is positive");

	return outcome;
}

TGTestOutcome TGFlattenChatStateTestEffectiveChatMutedUsesChatOwnMuteForWhenUseDefaultIsFalse(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGEffectiveChatMuted(NO, 3600, 0),
			"when use_default_mute_for is false, a positive chat mute_for must make the chat muted");
	TGTestExpectTrue(&outcome, !TGEffectiveChatMuted(NO, 0, 3600),
			"when use_default_mute_for is false, the scope default must be ignored");

	return outcome;
}
