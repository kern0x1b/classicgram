#import "tg_invite_link_subscription_guard_tests.h"
#import "../../src/Screens/Contacts/TGInviteLinkSubscriptionGuard.h"
#import "TDLib.h"

static TDChatInviteLink *TGInviteLinkSubscriptionGuardTestLink(TDStarSubscriptionPricing *pricing) {
	return [[TDChatInviteLink alloc] initWithInviteLink:@"https://t.me/+abc" name:@"" creatorUserId:0 date:0 editDate:0
										 expirationDate:0
									subscriptionPricing:pricing
											memberLimit:0
											memberCount:0
									 expiredMemberCount:0
								pendingJoinRequestCount:0
									 createsJoinRequest:NO
											  isPrimary:NO
											  isRevoked:NO];
}

TGTestOutcome TGInviteLinkSubscriptionGuardTestNilLinkIsNotSubscription(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, !TGInviteLinkIsSubscriptionLink(nil),
			"a nil link must never be treated as a paid subscription link");

	return outcome;
}

TGTestOutcome TGInviteLinkSubscriptionGuardTestZeroStarCountIsNotSubscription(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatInviteLink *link = TGInviteLinkSubscriptionGuardTestLink([[TDStarSubscriptionPricing alloc] initWithPeriod:2592000 starCount:0]);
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

	TDChatInviteLink *link = TGInviteLinkSubscriptionGuardTestLink([[TDStarSubscriptionPricing alloc] initWithPeriod:2592000 starCount:10]);
	TGTestExpectTrue(&outcome, TGInviteLinkIsSubscriptionLink(link),
			"a link with a positive subscription star count must never offer expiry/uses/approval editing, per td_api.tl's editChatInviteLink note that expiration_date, member_limit and creates_join_request must not be used for a subscription link");

	return outcome;
}

TGTestOutcome TGInviteLinkSubscriptionGuardTestNegativeStarCountIsNotSubscription(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDChatInviteLink *link = TGInviteLinkSubscriptionGuardTestLink([[TDStarSubscriptionPricing alloc] initWithPeriod:2592000 starCount:-1]);
	TGTestExpectTrue(&outcome, !TGInviteLinkIsSubscriptionLink(link),
			"a negative star count is not a valid subscription price and must not be treated as one");

	return outcome;
}
