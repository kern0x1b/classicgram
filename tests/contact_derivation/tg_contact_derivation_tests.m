#import "tg_contact_derivation_tests.h"
#import "../../src/TDLibClient/TGContactDerivation.h"
#import "TDAcceptedGiftTypes.h"
#import "TDBlockList.h"
#import "TDBlockListMain.h"
#import "TDBlockListStories.h"

TGTestOutcome TGContactDerivationTestUsernameStatus(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, [TGContactUsernameStatus(TDCheckChatUsernameResultKindCheckChatUsernameResultOk) isEqualToString:@"ok"],
			"an available username reads as ok");
	TGTestExpectTrue(&outcome, [TGContactUsernameStatus(TDCheckChatUsernameResultKindCheckChatUsernameResultUsernameInvalid) isEqualToString:@"invalid"],
			"a malformed username reads as invalid");
	TGTestExpectTrue(&outcome, [TGContactUsernameStatus(TDCheckChatUsernameResultKindCheckChatUsernameResultUsernameOccupied) isEqualToString:@"occupied"],
			"a username held by another account reads as occupied");
	TGTestExpectTrue(&outcome, [TGContactUsernameStatus(TDCheckChatUsernameResultKindCheckChatUsernameResultUsernamePurchasable) isEqualToString:@"purchasable"],
			"a username that can be bought reads as purchasable");
	TGTestExpectTrue(&outcome, [TGContactUsernameStatus(TDCheckChatUsernameResultKindCheckChatUsernameResultPublicChatsTooMany) isEqualToString:@"too_many"],
			"too many public chats reads as too_many");
	TGTestExpectTrue(&outcome, [TGContactUsernameStatus(TDCheckChatUsernameResultKindCheckChatUsernameResultPublicGroupsUnavailable) isEqualToString:@"unavailable"],
			"unavailable public groups read as unavailable");

	return outcome;
}

TGTestOutcome TGContactDerivationTestGiftAcceptance(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TDAcceptedGiftTypes *none = [[TDAcceptedGiftTypes alloc] initWithUnlimitedGifts:NO limitedGifts:NO upgradedGifts:NO giftsFromChannels:NO premiumSubscription:NO];
	TGTestExpectTrue(&outcome, !TGContactAcceptsGifts(none) && !TGContactAcceptsPremiumGift(none),
			"a user who accepts no gift types takes neither gifts nor premium gifts");

	TDAcceptedGiftTypes *unlimited = [[TDAcceptedGiftTypes alloc] initWithUnlimitedGifts:YES limitedGifts:NO upgradedGifts:NO giftsFromChannels:NO premiumSubscription:NO];
	TGTestExpectTrue(&outcome, TGContactAcceptsGifts(unlimited), "unlimited gifts count as accepting gifts");
	TDAcceptedGiftTypes *limited = [[TDAcceptedGiftTypes alloc] initWithUnlimitedGifts:NO limitedGifts:YES upgradedGifts:NO giftsFromChannels:NO premiumSubscription:NO];
	TGTestExpectTrue(&outcome, TGContactAcceptsGifts(limited), "limited gifts count as accepting gifts");
	TDAcceptedGiftTypes *upgraded = [[TDAcceptedGiftTypes alloc] initWithUnlimitedGifts:NO limitedGifts:NO upgradedGifts:YES giftsFromChannels:NO premiumSubscription:NO];
	TGTestExpectTrue(&outcome, TGContactAcceptsGifts(upgraded), "upgraded gifts count as accepting gifts");

	TDAcceptedGiftTypes *premium = [[TDAcceptedGiftTypes alloc] initWithUnlimitedGifts:NO limitedGifts:NO upgradedGifts:NO giftsFromChannels:NO premiumSubscription:YES];
	TGTestExpectTrue(&outcome, TGContactAcceptsPremiumGift(premium) && !TGContactAcceptsGifts(premium),
			"a premium subscription gift is accepted without accepting regular gifts");

	TDAcceptedGiftTypes *channels = [[TDAcceptedGiftTypes alloc] initWithUnlimitedGifts:NO limitedGifts:NO upgradedGifts:NO giftsFromChannels:YES premiumSubscription:NO];
	TGTestExpectTrue(&outcome, !TGContactAcceptsGifts(channels),
			"gifts from channels alone do not count as accepting gifts from this user");

	return outcome;
}

TGTestOutcome TGContactDerivationTestBlockState(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, !TGContactIsBlocked(nil), "a user without a block list is not blocked");
	TGTestExpectTrue(&outcome, TGContactIsBlocked([[TDBlockListMain alloc] init]),
			"a user on the main block list is blocked");
	TGTestExpectTrue(&outcome, !TGContactIsBlocked([[TDBlockListStories alloc] init]),
			"a user blocked only from stories is not blocked");

	return outcome;
}

TGTestOutcome TGContactDerivationTestBlockReason(void) {
	TGTestOutcome outcome = TGTestOutcomeZero;

	TGTestExpectTrue(&outcome, TGContactCanSendBlockReason(TDCanSendMessageToUserResultKindCanSendMessageToUserResultOk) == nil,
			"a user who accepts messages has no block reason");
	TGTestExpectTrue(&outcome, TGContactCanSendBlockReason(TDCanSendMessageToUserResultKindCanSendMessageToUserResultUserHasPaidMessages) == nil,
			"a user who charges for messages has no block reason");
	TGTestExpectTrue(&outcome, [TGContactCanSendBlockReason(TDCanSendMessageToUserResultKindCanSendMessageToUserResultUserIsDeleted) isEqualToString:@"deleted"],
			"a deleted account gives the deleted block reason");
	TGTestExpectTrue(&outcome, [TGContactCanSendBlockReason(TDCanSendMessageToUserResultKindCanSendMessageToUserResultUserRestrictsNewChats) isEqualToString:@"restricted"],
			"a user who restricts new chats gives the restricted block reason");

	return outcome;
}
