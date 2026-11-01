#import "tg_invite_link_subscription_guard_tests.h"
#import "TDFixtures.h"
#import "../../src/Screens/Contacts/TGInviteLinkSubscriptionGuard.h"
#import "TDChatInviteLink.h"

static TDChatInviteLink *TGInviteLinkSubscriptionGuardTestLink(NSNumber *starCount) {
	NSMutableDictionary *json = [TDFixtureJSON(@"chatInviteLink", @{
		@"invite_link" : @"https://t.me/+abc",
		@"name" : @"",
	}) mutableCopy];
	if (starCount)
		json[@"subscription_pricing"] = TDFixtureJSON(@"starSubscriptionPricing", @{
			@"period" : @2592000,
			@"star_count" : starCount});
	return [TDChatInviteLink objectWithJSON:json];
}

TGTestOutcome TGInviteLinkSubscriptionGuardTestNilLinkIsNotSubscription(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, !TGInviteLinkIsSubscriptionLink(nil),
			"a nil link must never be treated as a paid subscription link");

	return outcome;
}

TGTestOutcome TGInviteLinkSubscriptionGuardTestZeroStarCountIsNotSubscription(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatInviteLink *link = TGInviteLinkSubscriptionGuardTestLink(@0);
	TGTestExpectTrue(&outcome, !TGInviteLinkIsSubscriptionLink(link),
			"a zero star count must not offer expiry/uses/approval editing as a subscription link");

	return outcome;
}

TGTestOutcome TGInviteLinkSubscriptionGuardTestMissingStarCountIsNotSubscription(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatInviteLink *link = TGInviteLinkSubscriptionGuardTestLink(nil);
	TGTestExpectTrue(&outcome, !TGInviteLinkIsSubscriptionLink(link),
		"an ordinary link with no subscription pricing must edit via editChatInviteLink");

	return outcome;
}

TGTestOutcome TGInviteLinkSubscriptionGuardTestPositiveStarCountIsSubscription(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatInviteLink *link = TGInviteLinkSubscriptionGuardTestLink(@10);
	TGTestExpectTrue(&outcome, TGInviteLinkIsSubscriptionLink(link),
			"a link with a positive subscription star count must never offer expiry/uses/approval editing, per td_api.tl's editChatInviteLink note that expiration_date, member_limit and creates_join_request must not be used for a subscription link");

	return outcome;
}

TGTestOutcome TGInviteLinkSubscriptionGuardTestNegativeStarCountIsNotSubscription(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatInviteLink *link = TGInviteLinkSubscriptionGuardTestLink(@(-1));
	TGTestExpectTrue(&outcome, !TGInviteLinkIsSubscriptionLink(link),
			"a negative star count is not a valid subscription price and must not be treated as one");

	return outcome;
}
