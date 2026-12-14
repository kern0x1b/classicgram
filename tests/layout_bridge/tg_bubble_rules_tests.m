#import "tg_bubble_rules_tests.h"

#import "../../src/Wire/Message/TGMessageBubbleRules.h"

#import <Foundation/Foundation.h>

static TGMessageForwardOriginFacts TGBubbleRulesOrigin(void) {
	TGMessageForwardOriginFacts facts = {
		.hasForwardFrom = YES,
		.originHidden = NO,
		.originChannel = NO,
		.hasForwardUser = NO,
		.hasForwardChat = NO,
		.hasForwardMessage = NO,
	};
	return facts;
}

TGTestOutcome TGBubbleRulesTestReachableNeedsAFromAndNotAHiddenOrigin(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGMessageForwardOriginFacts noFrom = TGBubbleRulesOrigin();
	noFrom.hasForwardFrom = NO;
	noFrom.hasForwardUser = YES;
	TGTestExpectTrue(&outcome, !TGMessageForwardOriginIsReachable(noFrom),
			"a message without a forward header has no reachable origin, even with a user id");

	TGMessageForwardOriginFacts hidden = TGBubbleRulesOrigin();
	hidden.originHidden = YES;
	hidden.hasForwardUser = YES;
	hidden.hasForwardChat = YES;
	TGTestExpectTrue(&outcome, !TGMessageForwardOriginIsReachable(hidden),
			"a hidden-user origin is never reachable");

	return outcome;
}

TGTestOutcome TGBubbleRulesTestChannelOriginNeedsChatAndMessage(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGMessageForwardOriginFacts both = TGBubbleRulesOrigin();
	both.originChannel = YES;
	both.hasForwardChat = YES;
	both.hasForwardMessage = YES;
	TGTestExpectTrue(&outcome, TGMessageForwardOriginIsReachable(both),
			"a channel origin with a chat and a message id is reachable");

	TGMessageForwardOriginFacts noMessage = both;
	noMessage.hasForwardMessage = NO;
	TGTestExpectTrue(&outcome, !TGMessageForwardOriginIsReachable(noMessage),
			"a channel origin without a message id is not reachable");

	TGMessageForwardOriginFacts userOnly = both;
	userOnly.hasForwardChat = NO;
	userOnly.hasForwardUser = YES;
	TGTestExpectTrue(&outcome, !TGMessageForwardOriginIsReachable(userOnly),
			"a channel origin is judged by chat and message, not by a user id");

	return outcome;
}

TGTestOutcome TGBubbleRulesTestUserOriginIsReachableWithoutChat(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGMessageForwardOriginFacts user = TGBubbleRulesOrigin();
	user.hasForwardUser = YES;
	TGTestExpectTrue(&outcome, TGMessageForwardOriginIsReachable(user),
			"a forwarded user is reachable with a user id alone");

	TGMessageForwardOriginFacts chat = TGBubbleRulesOrigin();
	chat.hasForwardChat = YES;
	TGTestExpectTrue(&outcome, TGMessageForwardOriginIsReachable(chat),
			"any other origin is reachable with a chat id");

	TGMessageForwardOriginFacts nothing = TGBubbleRulesOrigin();
	TGTestExpectTrue(&outcome, !TGMessageForwardOriginIsReachable(nothing),
			"an origin with neither a user nor a chat is not reachable");

	return outcome;
}

TGTestOutcome TGBubbleRulesTestForwardAvatarOnlyInSavedMessages(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGMessageForwardAvatarFacts saved = {
		.hasForwardFrom = YES,
		.inSavedMessages = YES,
		.hasForwardUser = YES,
		.hasForwardChat = NO,
	};
	TGTestExpectTrue(&outcome, TGMessageRowCarriesForwardAvatar(saved),
			"a forwarded user in Saved Messages carries an avatar");

	TGMessageForwardAvatarFacts elsewhere = saved;
	elsewhere.inSavedMessages = NO;
	TGTestExpectTrue(&outcome, !TGMessageRowCarriesForwardAvatar(elsewhere),
			"outside Saved Messages no row carries a forward avatar");

	TGMessageForwardAvatarFacts unknown = saved;
	unknown.hasForwardUser = NO;
	TGTestExpectTrue(&outcome, !TGMessageRowCarriesForwardAvatar(unknown),
			"a forward with neither a user nor a chat carries no avatar");

	return outcome;
}

TGTestOutcome TGBubbleRulesTestIndentedInGroupFollowsSenderName(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGMessageBubbleIndented(NO, YES, YES, NO),
			"an incoming group message with a known sender name is indented");
	TGTestExpectTrue(&outcome, !TGMessageBubbleIndented(NO, YES, NO, YES),
			"inside a group the forward avatar does not decide the indent");

	return outcome;
}

TGTestOutcome TGBubbleRulesTestIndentedOutgoingIsNeverIndented(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, !TGMessageBubbleIndented(YES, YES, YES, YES),
			"an outgoing message in a group is never indented");
	TGTestExpectTrue(&outcome, !TGMessageBubbleIndented(YES, NO, NO, YES),
			"an outgoing message outside a group is never indented");

	return outcome;
}

TGTestOutcome TGBubbleRulesTestIndentedOutsideGroupFollowsForwardAvatar(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGMessageBubbleIndented(NO, NO, NO, YES),
			"an incoming message outside a group is indented when it carries a forward avatar");
	TGTestExpectTrue(&outcome, !TGMessageBubbleIndented(NO, NO, YES, NO),
			"an incoming message outside a group without an avatar is not indented");

	return outcome;
}

TGTestOutcome TGBubbleRulesTestStickerAndLocationTextIsHidden(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGMessageBubbleTextFacts sticker = {0};
	sticker.sticker = YES;
	TGTestExpectTrue(&outcome, TGMessageBubbleTextIsHidden(sticker),
			"a sticker has no bubble text");

	TGMessageBubbleTextFacts location = {0};
	location.location = YES;
	TGTestExpectTrue(&outcome, TGMessageBubbleTextIsHidden(location),
			"a location has no bubble text");

	TGMessageBubbleTextFacts plain = {0};
	TGTestExpectTrue(&outcome, !TGMessageBubbleTextIsHidden(plain),
			"a plain text message keeps its bubble text");

	return outcome;
}

TGTestOutcome TGBubbleRulesTestLiveLocationWithoutCountdownIsNotHidden(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGMessageBubbleTextFacts live = {0};
	live.liveLocation = YES;
	TGTestExpectTrue(&outcome, !TGMessageBubbleTextIsHidden(live),
			"a live location without a countdown keeps its caption as bubble text");

	TGMessageBubbleTextFacts counting = live;
	counting.liveCountdown = YES;
	TGTestExpectTrue(&outcome, !TGMessageBubbleTextIsHidden(counting),
			"a live location with a countdown is composed, not hidden");
	TGTestExpectTrue(&outcome, !TGMessageBubbleTextIsPlainMessage(counting),
			"a live location with a countdown does not use the plain message text");

	return outcome;
}

TGTestOutcome TGBubbleRulesTestPlainTextUnlessSpecialCase(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGMessageBubbleTextFacts plain = {0};
	TGTestExpectTrue(&outcome, TGMessageBubbleTextIsPlainMessage(plain),
			"an ordinary text message uses the plain message text");

	TGMessageBubbleTextFacts burn = {0};
	burn.burnLabel = YES;
	TGTestExpectTrue(&outcome, !TGMessageBubbleTextIsPlainMessage(burn),
			"a self-destructing message does not use the plain message text");

	TGMessageBubbleTextFacts sticker = {0};
	sticker.sticker = YES;
	TGTestExpectTrue(&outcome, !TGMessageBubbleTextIsPlainMessage(sticker),
			"a sticker does not use the plain message text");

	TGMessageBubbleTextFacts location = {0};
	location.location = YES;
	TGTestExpectTrue(&outcome, !TGMessageBubbleTextIsPlainMessage(location),
			"a location does not use the plain message text");

	return outcome;
}
